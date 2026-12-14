import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';

/// Action ID attached to scheduled deadline notifications.
const String kMarkDoneActionId = 'mark_done';

/// Port abstracting OS notification scheduling for testability.
abstract class NotificationSchedulerPort {
  Future<void> initialize({
    DidReceiveNotificationResponseCallback? onSelectNotification,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundNotification,
  });

  Future<void> scheduleExact({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String payload,
  });

  Future<void> cancelById(int id);

  Future<void> cancelAll();
}

/// Concrete [NotificationSchedulerPort] backed by `flutter_local_notifications`.
class FlutterLocalNotificationsPort implements NotificationSchedulerPort {
  FlutterLocalNotificationsPort([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const String _channelId = 'kala_deadlines';
  static const String _channelName = 'Pengingat Tenggat Kala';
  static const String _channelDescription =
      'Notifikasi pengingat tugas dan kuis bernilai dari CeLOE.';

  @override
  Future<void> initialize({
    DidReceiveNotificationResponseCallback? onSelectNotification,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundNotification,
  }) async {
    if (_initialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          'kala_deadline_actions',
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              kMarkDoneActionId,
              'Tandai Selesai',
            ),
          ],
        ),
      ],
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: onSelectNotification,
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotification,
    );
    _initialized = true;
  }

  @override
  Future<void> scheduleExact({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String payload,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          kMarkDoneActionId,
          'Tandai Selesai',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: 'kala_deadline_actions',
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        try {
          await _plugin.zonedSchedule(
            id: id,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: title,
            body: body,
            payload: payload,
          );
        } on PlatformException catch (fallbackError) {
          debugPrint('Inexact alarm scheduling failed: ${fallbackError.code}');
        }
      } else {
        debugPrint('Notification scheduling failed: ${e.code}');
      }
    }
  }

  @override
  Future<void> cancelById(int id) async {
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

/// Top-level background notification action handler ("Tandai Selesai").
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationAction(
  NotificationResponse response,
) async {
  if (response.actionId != kMarkDoneActionId) return;
  final taskId = NotificationService.parseTaskIdPayload(response.payload);
  if (taskId == null) return;

  final db = AppDatabase();
  try {
    final service = NotificationService(
      db: db,
      scheduler: FlutterLocalNotificationsPort(),
    );
    await db.taskDao.markCompleted(taskId, true);
    await service.cancelNotificationsForTask(taskId);
  } finally {
    await db.close();
  }
}

/// Schedules and cancels exact local alarms backed by SQLite state.
class NotificationService {
  NotificationService({
    required this._db,
    NotificationSchedulerPort? scheduler,
    this.timeZoneName = 'Asia/Jakarta',
  }) : _scheduler = scheduler ?? FlutterLocalNotificationsPort();

  final AppDatabase _db;
  final NotificationSchedulerPort _scheduler;
  final String timeZoneName;

  static const Duration maxSchedulingHorizon = Duration(days: 30);

  /// Initializes timezone database and OS notification plugin.
  Future<void> initialize({
    void Function(int taskId)? onOpenTask,
  }) async {
    _ensureTimezoneInitialized();
    await _scheduler.initialize(
      onSelectNotification: (response) async {
        final taskId = parseTaskIdPayload(response.payload);
        if (taskId == null) return;
        if (response.actionId == kMarkDoneActionId) {
          await _db.taskDao.markCompleted(taskId, true);
          await cancelNotificationsForTask(taskId);
          return;
        }
        onOpenTask?.call(taskId);
      },
      onBackgroundNotification: onBackgroundNotificationAction,
    );
  }

  /// Generates a stable positive 31-bit integer ID for OS AlarmManager.
  static int notificationIdFor(int taskId, int offsetMinutes) {
    final hash = ((taskId * 1000003) ^ (offsetMinutes * 97)) & 0x7FFFFFFF;
    return hash == 0 ? 1 : hash;
  }

  /// Parses `"task:<id>"` notification payloads.
  static int? parseTaskIdPayload(String? payload) {
    if (payload == null || !payload.startsWith('task:')) return null;
    return int.tryParse(payload.substring(5));
  }

  /// Parses comma-separated custom reminder offsets in minutes.
  static List<int> parseCustomOffsets(String? encoded) {
    if (encoded == null || encoded.trim().isEmpty) return const [];
    final offsets = <int>[];
    for (final part in encoded.split(',')) {
      final parsed = int.tryParse(part.trim());
      if (parsed != null && parsed > 0) {
        offsets.add(parsed);
      }
    }
    return offsets;
  }

  /// Formats an offset in minutes into a concise Indonesian label.
  static String formatOffsetLabel(int offsetMinutes) {
    if (offsetMinutes >= 1440 && offsetMinutes % 1440 == 0) {
      return 'H-${offsetMinutes ~/ 1440} Hari';
    }
    if (offsetMinutes >= 60 && offsetMinutes % 60 == 0) {
      return 'H-${offsetMinutes ~/ 60} Jam';
    }
    return 'H-$offsetMinutes Menit';
  }

  /// Schedules exact alarms for [task] using global rules and per-task overrides.
  Future<void> scheduleNotificationsForTask(
    Task task, {
    DateTime? now,
    List<ReminderRule>? preloadedRules,
  }) async {
    _ensureTimezoneInitialized();
    await cancelNotificationsForTask(task.id);

    final effectiveDeadline = task.deadline ?? task.localTargetDeadline;
    if (effectiveDeadline == null || task.isCompleted || task.isMuted) {
      return;
    }

    final currentUtc = (now ?? DateTime.now()).toUtc();
    final deadlineUtc = effectiveDeadline.toUtc();
    if (!deadlineUtc.isAfter(currentUtc)) {
      return;
    }
    if (deadlineUtc.isAfter(currentUtc.add(maxSchedulingHorizon))) {
      return;
    }

    final rules = preloadedRules ?? await _db.reminderDao.getEnabledRules();
    final offsetLabels = <int, String>{};
    for (final rule in rules) {
      if (rule.offsetMinutes > 0) {
        offsetLabels[rule.offsetMinutes] = rule.label;
      }
    }
    for (final customOffset in parseCustomOffsets(task.customReminderOffsets)) {
      offsetLabels.putIfAbsent(
        customOffset,
        () => formatOffsetLabel(customOffset),
      );
    }

    if (offsetLabels.isEmpty) return;

    final location = tz.getLocation(timeZoneName);
    final deadlineLocal = tz.TZDateTime.from(deadlineUtc, location);
    final timeStr = DateFormat('HH:mm').format(deadlineLocal);

    final scheduledRows = <ScheduledNotificationsCompanion>[];
    for (final entry in offsetLabels.entries) {
      final offset = entry.key;
      final label = entry.value;
      final triggerUtc = deadlineUtc.subtract(Duration(minutes: offset));
      if (!triggerUtc.isAfter(currentUtc)) {
        continue;
      }

      final notificationId = notificationIdFor(task.id, offset);
      final scheduledTz = tz.TZDateTime.from(triggerUtc, location);
      final title = '$label: ${task.title}';
      final body = '${task.courseName} (Batas: $timeStr WIB)';

      await _scheduler.scheduleExact(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledTz,
        payload: 'task:${task.id}',
      );

      scheduledRows.add(
        ScheduledNotificationsCompanion.insert(
          notificationId: Value(notificationId),
          taskId: task.id,
          scheduledTime: triggerUtc,
          offsetMinutes: offset,
        ),
      );
    }

    if (scheduledRows.isNotEmpty) {
      await _db.reminderDao.replaceScheduledForTask(task.id, scheduledRows);
    }
  }

  /// Cancels every scheduled OS notification associated with [taskId].
  Future<void> cancelNotificationsForTask(int taskId) async {
    final existing = await _db.reminderDao.getScheduledForTask(taskId);
    for (final row in existing) {
      try {
        await _scheduler.cancelById(row.notificationId);
      } catch (e) {
        debugPrint('Failed cancelling notification ${row.notificationId}: $e');
      }
    }
    await _db.reminderDao.deleteScheduledForTask(taskId);
  }

  /// Cancels every scheduled OS notification across the entire app.
  Future<void> cancelAllNotifications() async {
    try {
      await _scheduler.cancelAll();
    } catch (e) {
      debugPrint('Failed cancelling all notifications: $e');
    }
    await _db.delete(_db.scheduledNotifications).go();
  }

  /// Cancels every scheduled OS notification for tasks in [courseId].
  Future<void> cancelNotificationsForCourse(int courseId) async {
    final taskIds = await _db.taskDao.getTaskIdsForCourse(courseId);
    for (final taskId in taskIds) {
      await cancelNotificationsForTask(taskId);
    }
  }

  /// Schedules notifications only for upcoming tasks that currently lack scheduled rows.
  Future<void> scheduleMissingUpcomingNotifications({DateTime? now}) async {
    final candidates = await _db.taskDao.getUpcomingIncompleteUnmutedTasks();
    if (candidates.isEmpty) return;

    final scheduledTaskIds = await _db.reminderDao.getScheduledTaskIds();
    final enabledRules = await _db.reminderDao.getEnabledRules();
    for (final task in candidates) {
      if (!scheduledTaskIds.contains(task.id)) {
        await scheduleNotificationsForTask(
          task,
          now: now,
          preloadedRules: enabledRules,
        );
      }
    }
  }

  /// Re-evaluates all incomplete, unmuted tasks within the 30-day alarm window.
  Future<void> rescheduleAllUpcomingNotifications({DateTime? now}) async {
    final candidates = await _db.taskDao.getUpcomingIncompleteUnmutedTasks();
    if (candidates.isEmpty) return;

    final enabledRules = await _db.reminderDao.getEnabledRules();
    for (final task in candidates) {
      await scheduleNotificationsForTask(
        task,
        now: now,
        preloadedRules: enabledRules,
      );
    }
  }

  void _ensureTimezoneInitialized() {
    if (!tz.timeZoneDatabase.isInitialized) {
      tz_data.initializeTimeZones();
    }
  }
}
