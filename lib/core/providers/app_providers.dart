import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../services/background_sync_service.dart';
import '../services/ical_data_source.dart';
import '../services/moodle_api_service.dart';
import '../services/notification_service.dart';
import '../services/secure_storage_service.dart';
import '../services/sync_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
});

final moodleApiProvider = Provider<MoodleApiService>((ref) {
  return MoodleApiService(
    dio: ref.watch(dioProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

final icalDataSourceProvider = Provider<IcalDataSource>((ref) {
  return IcalDataSource(
    dio: ref.watch(dioProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(db: ref.watch(appDatabaseProvider));
});

final backgroundSyncServiceProvider = Provider<BackgroundSyncService>((ref) {
  return const BackgroundSyncService();
});

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository(
    db: ref.watch(appDatabaseProvider),
    storage: ref.watch(secureStorageProvider),
    moodleApi: ref.watch(moodleApiProvider),
    icalSource: ref.watch(icalDataSourceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
});

final visibleTasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(appDatabaseProvider).taskDao.watchVisibleTasks();
});

final allCoursesProvider = StreamProvider<List<Course>>((ref) {
  return ref.watch(appDatabaseProvider).courseDao.watchAllCourses();
});

final visibleCoursesProvider = StreamProvider<List<Course>>((ref) {
  return ref.watch(appDatabaseProvider).courseDao.watchVisibleCourses();
});

final reminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  return ref.watch(appDatabaseProvider).reminderDao.watchRules();
});

final recentSyncLogsProvider = StreamProvider<List<SyncLog>>((ref) {
  return ref.watch(appDatabaseProvider).syncLogDao.watchRecentLogs(limit: 10);
});

final taskByIdProvider = StreamProvider.family<Task?, int>((ref, taskId) {
  return ref.watch(appDatabaseProvider).taskDao.watchTaskById(taskId);
});

/// Async onboarding gate flag backed by [SecureStorageService].
class OnboardingCompletedNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.watch(secureStorageProvider).getOnboardingCompleted();
  }

  Future<void> setCompleted(bool value) async {
    await ref.read(secureStorageProvider).setOnboardingCompleted(value);
    state = AsyncData(value);
  }
}

final onboardingCompletedProvider =
    AsyncNotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);

/// Current auth mode (`'API'` or `'ICAL'`).
final authModeProvider = FutureProvider<String?>((ref) {
  return ref.watch(secureStorageProvider).getAuthMode();
});

/// Current periodic sync interval in hours.
class SyncIntervalNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() {
    return ref.watch(secureStorageProvider).getSyncIntervalHours();
  }

  Future<void> setHours(int hours) async {
    await ref.read(secureStorageProvider).setSyncIntervalHours(hours);
    await ref.read(backgroundSyncServiceProvider).schedulePeriodicSync(hours);
    state = AsyncData(hours);
  }
}

final syncIntervalProvider = AsyncNotifierProvider<SyncIntervalNotifier, int>(
  SyncIntervalNotifier.new,
);

/// Toggle for showing ungraded `assign`/`quiz`/`vpl`/`workshop` practice items.
class IncludeUngradedPracticeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return ref.watch(secureStorageProvider).getIncludeUngradedPractice();
  }

  Future<void> setEnabled(bool enabled) async {
    await ref.read(secureStorageProvider).setIncludeUngradedPractice(enabled);
    state = AsyncData(enabled);
  }
}

final includeUngradedPracticeProvider =
    AsyncNotifierProvider<IncludeUngradedPracticeNotifier, bool>(
  IncludeUngradedPracticeNotifier.new,
);
