import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/models/lms_models.dart';
import 'package:kala/core/services/ical_data_source.dart';
import 'package:kala/core/services/lms_data_source.dart';
import 'package:kala/core/services/moodle_api_service.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:kala/core/services/secure_storage_service.dart';
import 'package:kala/core/services/sync_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/timezone.dart' as tz;

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockMoodleApiService extends Mock implements MoodleApiService {}

class MockIcalDataSource extends Mock implements IcalDataSource {}

class _RecordingScheduler implements NotificationSchedulerPort {
  final List<int> scheduledIds = [];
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
    scheduledIds.add(id);
  }

  @override
  Future<void> cancelById(int id) async {
    cancelledIds.add(id);
    scheduledIds.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    scheduledIds.clear();
  }
}

void main() {
  late AppDatabase db;
  late MockSecureStorageService storage;
  late MockMoodleApiService moodleApi;
  late MockIcalDataSource icalSource;
  late _RecordingScheduler scheduler;
  late NotificationService notificationService;
  late SyncRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = MockSecureStorageService();
    moodleApi = MockMoodleApiService();
    icalSource = MockIcalDataSource();
    scheduler = _RecordingScheduler();
    notificationService = NotificationService(db: db, scheduler: scheduler);
    repo = SyncRepository(
      db: db,
      storage: storage,
      moodleApi: moodleApi,
      icalSource: icalSource,
      notificationService: notificationService,
    );

    when(() => storage.getAuthMode())
        .thenAnswer((_) async => SecureStorageService.authModeApi);
    when(() => storage.getIncludeUngradedPractice())
        .thenAnswer((_) async => false);
  });

  tearDown(() async {
    await db.close();
  });

  test('inserts new task, reschedules on deadline change, preserves completion',
      () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final deadline1 = now.add(const Duration(days: 2));

    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer(
      (_) async => LmsFetchResult(
        courses: const [
          LmsCourse(courseId: 10, fullname: 'Struktur Data', shortname: 'STD'),
        ],
        tasks: [
          SyncedTaskCandidate(
            externalUid: 'moodle:10:assign:1',
            courseId: 10,
            cmid: 100,
            title: 'Tugas 1',
            courseName: 'Struktur Data',
            moduleType: 'assign',
            deadline: deadline1,
            isGraded: true,
            gradeMax: 100,
            lmsStatus: 'pending',
            isAutoCompleted: false,
          ),
        ],
      ),
    );

    final count1 = await repo.syncNow(now: now);
    expect(count1, 1);

    final stored1 = await db.taskDao.findByExternalUid('moodle:10:assign:1');
    expect(stored1, isNotNull);
    expect(await db.reminderDao.getScheduledForTask(stored1!.id), hasLength(3));

    // Lecturer extends deadline -> must update deadline and reschedule alarms.
    final deadline2 = now.add(const Duration(days: 4));
    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer(
      (_) async => LmsFetchResult(
        courses: const [
          LmsCourse(courseId: 10, fullname: 'Struktur Data', shortname: 'STD'),
        ],
        tasks: [
          SyncedTaskCandidate(
            externalUid: 'moodle:10:assign:1',
            courseId: 10,
            cmid: 100,
            title: 'Tugas 1',
            courseName: 'Struktur Data',
            moduleType: 'assign',
            deadline: deadline2,
            isGraded: true,
            gradeMax: 100,
            lmsStatus: 'pending',
            isAutoCompleted: false,
          ),
        ],
      ),
    );

    await repo.syncNow(now: now);
    final stored2 = await db.taskDao.findByExternalUid('moodle:10:assign:1');
    expect(stored2!.deadline!.toUtc(), deadline2);
    expect(scheduler.cancelledIds, isNotEmpty);

    // User marks completed manually -> unchanged deadline sync must preserve it.
    await db.taskDao.markCompleted(stored2.id, true);
    await notificationService.cancelNotificationsForTask(stored2.id);

    await repo.syncNow(now: now);
    final stored3 = await db.taskDao.findByExternalUid('moodle:10:assign:1');
    expect(stored3!.isCompleted, isTrue);
    expect(await db.reminderDao.getScheduledForTask(stored3.id), isEmpty);
  });

  test('auto-completes task and cancels alarms when LMS status is submitted',
      () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final deadline = now.add(const Duration(days: 2));

    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer(
      (_) async => LmsFetchResult(
        courses: const [],
        tasks: [
          SyncedTaskCandidate(
            externalUid: 'moodle:10:quiz:7',
            courseId: 10,
            title: 'Kuis 2',
            courseName: 'Basis Data',
            moduleType: 'quiz',
            deadline: deadline,
            isGraded: true,
            gradeMax: 100,
            lmsStatus: 'pending',
            isAutoCompleted: false,
          ),
        ],
      ),
    );
    await repo.syncNow(now: now);

    // Now student finishes the quiz on CeLOE.
    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer(
      (_) async => LmsFetchResult(
        courses: const [],
        tasks: [
          SyncedTaskCandidate(
            externalUid: 'moodle:10:quiz:7',
            courseId: 10,
            title: 'Kuis 2',
            courseName: 'Basis Data',
            moduleType: 'quiz',
            deadline: deadline,
            isGraded: true,
            gradeMax: 100,
            lmsStatus: 'submitted',
            isAutoCompleted: true,
          ),
        ],
      ),
    );
    await repo.syncNow(now: now);

    final stored = await db.taskDao.findByExternalUid('moodle:10:quiz:7');
    expect(stored!.isCompleted, isTrue);
    expect(await db.reminderDao.getScheduledForTask(stored.id), isEmpty);

    final lastLog = await db.syncLogDao.getLastLog();
    expect(lastLog!.status, 'SUCCESS');
  });

  test('logs FAILED sync status on LmsAuthException', () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenThrow(
      const LmsAuthException('Token kedaluwarsa', errorCode: 'invalidtoken'),
    );

    await expectLater(
      () => repo.syncNow(now: now),
      throwsA(isA<LmsAuthException>()),
    );

    final lastLog = await db.syncLogDao.getLastLog();
    expect(lastLog!.status, 'FAILED');
    expect(lastLog.errorMessage, 'Token kedaluwarsa');
  });

  test('deduplicates concurrent syncNow calls and clears guard after completion',
      () async {
    final now = DateTime.utc(2026, 12, 14, 10, 0);
    final deadline = now.add(const Duration(days: 2));
    final completer = Completer<LmsFetchResult>();

    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer((_) => completer.future);

    final future1 = repo.syncNow(now: now);
    final future2 = repo.syncNow(now: now);

    expect(identical(future1, future2), isTrue);

    completer.complete(
      LmsFetchResult(
        courses: const [
          LmsCourse(courseId: 10, fullname: 'Struktur Data', shortname: 'STD'),
        ],
        tasks: [
          SyncedTaskCandidate(
            externalUid: 'moodle:10:assign:99',
            courseId: 10,
            cmid: 199,
            title: 'Tugas Concurrent',
            courseName: 'Struktur Data',
            moduleType: 'assign',
            deadline: deadline,
            isGraded: true,
            gradeMax: 100,
            lmsStatus: 'pending',
            isAutoCompleted: false,
          ),
        ],
      ),
    );

    final results = await Future.wait([future1, future2]);
    expect(results, [1, 1]);
    verify(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).called(1);

    final stored = await db.taskDao.findByExternalUid('moodle:10:assign:99');
    expect(stored, isNotNull);

    // Subsequent sync after completion should run normally.
    when(() => moodleApi.fetchCoursesAndTasks(
          hiddenCourseIds: const {},
          includeUngradedPractice: false,
        )).thenAnswer(
      (_) async => const LmsFetchResult(courses: [], tasks: []),
    );
    final countAfter = await repo.syncNow(now: now);
    expect(countAfter, 0);
  });
}
