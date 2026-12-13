import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../database/app_database.dart';
import 'ical_data_source.dart';
import 'moodle_api_service.dart';
import 'notification_service.dart';
import 'secure_storage_service.dart';
import 'sync_repository.dart';

const String kPeriodicSyncUniqueName = 'id.ac.telkomuniversity.kala.sync';
const String kPeriodicSyncTaskName = 'kalaPeriodicSync';

/// Top-level Workmanager entry point executed in a background isolate.
@pragma('vm:entry-point')
void kalaCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    final db = AppDatabase();
    try {
      final storage = SecureStorageService();
      final onboarded = await storage.getOnboardingCompleted();
      if (!onboarded) return true;

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final notificationService = NotificationService(db: db);
      await notificationService.initialize();

      final repo = SyncRepository(
        db: db,
        storage: storage,
        moodleApi: MoodleApiService(dio: dio, storage: storage),
        icalSource: IcalDataSource(dio: dio, storage: storage),
        notificationService: notificationService,
      );

      await repo.syncNow();
      return true;
    } catch (e) {
      debugPrint('Background sync error: $e');
      return false;
    } finally {
      await db.close();
    }
  });
}

/// Manages periodic background sync registration with OS WorkManager / BGTaskScheduler.
class BackgroundSyncService {
  const BackgroundSyncService();

  bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (!_isMobilePlatform) return;
    await Workmanager().initialize(kalaCallbackDispatcher);
  }

  Future<void> schedulePeriodicSync(int intervalHours) async {
    if (!_isMobilePlatform) return;
    final clampedHours = intervalHours.clamp(1, 24);
    await Workmanager().registerPeriodicTask(
      kPeriodicSyncUniqueName,
      kPeriodicSyncTaskName,
      frequency: Duration(hours: clampedHours),
      initialDelay: const Duration(minutes: 15),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<void> cancelAll() async {
    if (!_isMobilePlatform) return;
    await Workmanager().cancelByUniqueName(kPeriodicSyncUniqueName);
  }
}
