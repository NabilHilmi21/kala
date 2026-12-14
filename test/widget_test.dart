import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/providers/app_providers.dart';
import 'package:kala/core/services/background_sync_service.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:kala/core/services/secure_storage_service.dart';
import 'package:kala/core/services/sync_repository.dart';
import 'package:kala/main.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements SecureStorageService {}

class _MockSyncRepository extends Mock implements SyncRepository {}

class _MockBackgroundSync extends Mock implements BackgroundSyncService {}

class _MockNotificationService extends Mock implements NotificationService {}

void main() {
  late AppDatabase db;
  late _MockSecureStorage storage;
  late _MockSyncRepository syncRepo;
  late _MockBackgroundSync bgSync;
  late _MockNotificationService notificationService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = _MockSecureStorage();
    syncRepo = _MockSyncRepository();
    bgSync = _MockBackgroundSync();
    notificationService = _MockNotificationService();

    when(() => storage.getAuthMode())
        .thenAnswer((_) async => SecureStorageService.authModeApi);
    when(() => storage.getSyncIntervalHours()).thenAnswer((_) async => 3);
    when(() => storage.getIncludeUngradedPractice())
        .thenAnswer((_) async => false);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('routes to OnboardingScreen when onboarding is incomplete',
      (tester) async {
    when(() => storage.getOnboardingCompleted()).thenAnswer((_) async => false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStorageProvider.overrideWithValue(storage),
          syncRepositoryProvider.overrideWithValue(syncRepo),
          backgroundSyncServiceProvider.overrideWithValue(bgSync),
          notificationServiceProvider.overrideWithValue(notificationService),
        ],
        child: const KalaApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk dengan SSO CeLOE'), findsOneWidget);
  });

  testWidgets('routes to DashboardScreen when onboarding is completed',
      (tester) async {
    when(() => storage.getOnboardingCompleted()).thenAnswer((_) async => true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          secureStorageProvider.overrideWithValue(storage),
          syncRepositoryProvider.overrideWithValue(syncRepo),
          backgroundSyncServiceProvider.overrideWithValue(bgSync),
          notificationServiceProvider.overrideWithValue(notificationService),
        ],
        child: const KalaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Kala'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Tugas'), findsWidgets);
    expect(find.text('Terlewat'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
