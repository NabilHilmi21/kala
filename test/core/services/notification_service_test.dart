import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCall {
  _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final String payload;
}

class _FakeScheduler implements NotificationSchedulerPort {
  final List<_ScheduledCall> scheduled = [];
  final List<int> cancelledIds = [];

  @override
  Future<void> initialize({
    DidReceiveNotificationResponseCallback? onSelectNotification,
    DidReceiveBackgroundNotificationResponseCallback? onBackgroundNotification,
  }) async {}

  @override
  Future<void> scheduleExact({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required String payload,
  }) async {
    scheduled.add(
      _ScheduledCall(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancelById(int id) async {
    cancelledIds.add(id);
    scheduled.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> cancelAll() async {
    scheduled.clear();
  }
}

void main() {
  late AppDatabase db;
  late _FakeScheduler scheduler;
  late NotificationService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    scheduler = _FakeScheduler();
    service = NotificationService(db: db, scheduler: scheduler);
  });

  tearDown(() async {
    await db.close();
  });

  test('schedules future reminders within 30 days and skips past offsets',
      () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    // 2 hours ahead -> H-1 Hari (1440m) and H-3 Jam (180m) are in the past;
    // only H-30 Menit (30m) is in the future.
    final deadline = now.add(const Duration(hours: 2));
    final task = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'Tugas 2 Struktur Data',
        courseName: 'Struktur Data',
        moduleType: 'assign',
        source: 'API',
        deadline: Value(deadline),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await service.scheduleNotificationsForTask(task, now: now);

    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.scheduled.first.title, 'H-30 Menit: Tugas 2 Struktur Data');
    expect(scheduler.scheduled.first.body, contains('Struktur Data'));
    expect(scheduler.scheduled.first.body, contains('WIB'));
    expect(scheduler.scheduled.first.payload, 'task:${task.id}');

    final dbRows = await db.reminderDao.getScheduledForTask(task.id);
    expect(dbRows, hasLength(1));
    expect(dbRows.first.offsetMinutes, 30);
  });

  test('skips tasks without deadline or beyond 30-day window', () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final noDueTask = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'VPL Tanpa Tenggat',
        courseName: 'Algoritma',
        moduleType: 'vpl',
        source: 'API',
        deadline: const Value(null),
        createdAt: now,
        updatedAt: now,
      ),
    );
    final farTask = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'UAS Jauh',
        courseName: 'Jaringan',
        moduleType: 'quiz',
        source: 'API',
        deadline: Value(now.add(const Duration(days: 45))),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await service.scheduleNotificationsForTask(noDueTask, now: now);
    await service.scheduleNotificationsForTask(farTask, now: now);

    expect(scheduler.scheduled, isEmpty);
  });

  test('uses localTargetDeadline and custom per-task offsets, then cancels',
      () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final task = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'H5P Interaktif',
        courseName: 'Interaksi Manusia Komputer',
        moduleType: 'h5p',
        source: 'API',
        deadline: const Value(null),
        localTargetDeadline: Value(now.add(const Duration(days: 2))),
        customReminderOffsets: const Value('15'),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await service.scheduleNotificationsForTask(task, now: now);

    // 3 default rules + 1 custom 15m rule = 4 scheduled alarms.
    expect(scheduler.scheduled, hasLength(4));
    expect(
      scheduler.scheduled.map((s) => s.title),
      contains('H-15 Menit: H5P Interaktif'),
    );

    await service.cancelNotificationsForTask(task.id);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelledIds, hasLength(4));
    expect(await db.reminderDao.getScheduledForTask(task.id), isEmpty);
  });

  test('does not schedule muted or completed tasks', () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final muted = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'Tugas Dibisukan',
        courseName: 'PBO',
        moduleType: 'assign',
        source: 'API',
        deadline: Value(now.add(const Duration(days: 2))),
        isMuted: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await service.scheduleNotificationsForTask(muted, now: now);
    expect(scheduler.scheduled, isEmpty);
  });
}
