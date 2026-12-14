import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/lms_models.dart';
import 'ical_data_source.dart';
import 'lms_data_source.dart';
import 'moodle_api_service.dart';
import 'notification_service.dart';
import 'secure_storage_service.dart';

/// Orchestrates LMS sync, Drift upsert, auto-completion, and alarm rescheduling.
class SyncRepository {
  SyncRepository({
    required this._db,
    required this._storage,
    required this._moodleApi,
    required this._icalSource,
    required this._notificationService,
  });

  final AppDatabase _db;
  final SecureStorageService _storage;
  final MoodleApiService _moodleApi;
  final IcalDataSource _icalSource;
  final NotificationService _notificationService;

  Future<int>? _inFlightSync;

  /// Runs a full sync using the configured source (`API` or `ICAL`).
  ///
  /// Concurrent calls reuse the active in-flight future to avoid racing on
  /// `tasks.external_uid` uniqueness constraints.
  Future<int> syncNow({DateTime? now}) {
    final active = _inFlightSync;
    if (active != null) return active;

    final future = _runSync(now: now);
    _inFlightSync = future;
    return future;
  }

  Future<int> _runSync({DateTime? now}) async {
    final currentUtc = (now ?? DateTime.now()).toUtc();
    try {
      final mode = await _storage.getAuthMode();
      final LmsDataSource activeSource =
          mode == SecureStorageService.authModeIcal ? _icalSource : _moodleApi;

      final hiddenCourseIds = await _db.courseDao.getHiddenCourseIds();
      final includeUngraded = await _storage.getIncludeUngradedPractice();

      final payload = await activeSource.fetchCoursesAndTasks(
        hiddenCourseIds: hiddenCourseIds,
        includeUngradedPractice: includeUngraded,
      );

      final tasksToSchedule = <Task>[];
      final taskIdsToCancel = <int>[];

      await _db.transaction(() async {
        for (final course in payload.courses) {
          await _db.courseDao.upsertCourse(
            courseId: course.courseId,
            fullname: course.fullname,
            shortname: course.shortname,
            endDate: course.endDate,
            updatedAt: currentUtc,
          );
        }

        for (final candidate in payload.tasks) {
          await _upsertTask(
            candidate,
            currentUtc,
            tasksToSchedule: tasksToSchedule,
            taskIdsToCancel: taskIdsToCancel,
          );
        }
      });

      for (final taskId in taskIdsToCancel) {
        await _notificationService.cancelNotificationsForTask(taskId);
      }

      if (tasksToSchedule.isNotEmpty) {
        final enabledRules = await _db.reminderDao.getEnabledRules();
        for (final task in tasksToSchedule) {
          await _notificationService.scheduleNotificationsForTask(
            task,
            now: currentUtc,
            preloadedRules: enabledRules,
          );
        }
      }

      await _notificationService.scheduleMissingUpcomingNotifications(
        now: currentUtc,
      );

      await _db.syncLogDao.insertLog(
        syncedAt: currentUtc,
        status: 'SUCCESS',
        tasksFound: payload.tasks.length,
      );
      return payload.tasks.length;
    } on LmsAuthException catch (e) {
      await _db.syncLogDao.insertLog(
        syncedAt: currentUtc,
        status: 'FAILED',
        errorMessage: e.message,
      );
      rethrow;
    } on LmsSyncException catch (e) {
      await _db.syncLogDao.insertLog(
        syncedAt: currentUtc,
        status: 'FAILED',
        errorMessage: e.message,
      );
      rethrow;
    } catch (_) {
      await _db.syncLogDao.insertLog(
        syncedAt: currentUtc,
        status: 'FAILED',
        errorMessage: 'Sinkronisasi gagal karena kesalahan tidak terduga.',
      );
      throw const LmsSyncException(
        'Sinkronisasi gagal karena kesalahan tidak terduga.',
      );
    } finally {
      _inFlightSync = null;
    }
  }

  Future<void> _upsertTask(
    SyncedTaskCandidate candidate,
    DateTime nowUtc, {
    required List<Task> tasksToSchedule,
    required List<int> taskIdsToCancel,
  }) async {
    final existing =
        await _db.taskDao.findByExternalUid(candidate.externalUid);
    final normalizedDeadline = candidate.deadline?.toUtc();

    if (existing == null) {
      final inserted = await _db.taskDao.insertTask(
        TasksCompanion.insert(
          externalUid: Value(candidate.externalUid),
          courseId: Value(candidate.courseId),
          cmid: Value(candidate.cmid),
          title: candidate.title,
          courseName: candidate.courseName,
          moduleType: candidate.moduleType,
          description: Value(candidate.description),
          activityUrl: Value(candidate.activityUrl),
          deadline: Value(normalizedDeadline),
          source: candidate.source,
          isGraded: Value(candidate.isGraded),
          gradeMax: Value(candidate.gradeMax),
          gradeRaw: Value(candidate.gradeRaw),
          lmsStatus: Value(candidate.lmsStatus),
          lockReason: Value(candidate.lockReason),
          isCompleted: Value(candidate.isAutoCompleted),
          createdAt: nowUtc,
          updatedAt: nowUtc,
        ),
      );

      if (!candidate.isAutoCompleted) {
        tasksToSchedule.add(inserted);
      }
      return;
    }

    final existingDeadline = existing.deadline?.toUtc();
    final deadlineChanged = existingDeadline != normalizedDeadline;
    final extended = normalizedDeadline != null &&
        (existingDeadline == null ||
            normalizedDeadline.isAfter(existingDeadline)) &&
        normalizedDeadline.isAfter(nowUtc);
    final reopenedStatus =
        (existing.lmsStatus == 'submitted' || existing.lmsStatus == 'graded') &&
            candidate.lmsStatus == 'pending';
    final reopenedOrExtended = extended || reopenedStatus;

    final nextCompleted = candidate.isAutoCompleted
        ? true
        : (existing.isCompleted && !reopenedOrExtended);

    final updated = await _db.taskDao.updateTaskById(
      existing.id,
      TasksCompanion(
        courseId: Value(candidate.courseId),
        cmid: Value(candidate.cmid),
        title: Value(candidate.title),
        courseName: Value(candidate.courseName),
        moduleType: Value(candidate.moduleType),
        description: Value(candidate.description),
        activityUrl: Value(candidate.activityUrl),
        deadline: Value(normalizedDeadline),
        source: Value(candidate.source),
        isGraded: Value(candidate.isGraded),
        gradeMax: Value(candidate.gradeMax),
        gradeRaw: Value(candidate.gradeRaw),
        lmsStatus: Value(candidate.lmsStatus),
        lockReason: Value(candidate.lockReason),
        isCompleted: Value(nextCompleted),
        updatedAt: Value(nowUtc),
      ),
    );

    if (nextCompleted) {
      taskIdsToCancel.add(updated.id);
    } else if (deadlineChanged) {
      tasksToSchedule.add(updated);
    }
  }
}
