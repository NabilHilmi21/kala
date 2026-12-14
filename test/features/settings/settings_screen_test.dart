import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/providers/app_providers.dart';
import 'package:kala/core/services/background_sync_service.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:kala/core/services/secure_storage_service.dart';
import 'package:kala/core/theme/app_theme.dart';
import 'package:kala/features/settings/presentation/settings_screen.dart';
import 'package:kala/features/settings/presentation/widgets/permission_health_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

class _FakeSecureStorage implements SecureStorageService {
  String? authMode = SecureStorageService.authModeApi;
  int syncIntervalHours = 3;
  bool includeUngraded = false;
  bool onboardingCompleted = true;
  bool cleared = false;

  @override
  Future<void> clearAll() async {
    cleared = true;
    authMode = null;
  }

  @override
  Future<String?> getAuthMode() async => authMode;

  @override
  Future<String?> getIcalUrl() async => null;

  @override
  Future<bool> getIncludeUngradedPractice() async => includeUngraded;

  @override
  Future<bool> getOnboardingCompleted() async => onboardingCompleted;

  @override
  Future<String?> getPrivateToken() async => null;

  @override
  Future<String?> getSiteUrl() async => 'https://lms.telkomuniversity.ac.id';

  @override
  Future<int> getSyncIntervalHours() async => syncIntervalHours;

  @override
  Future<String?> getWsToken() async => 'token';

  @override
  Future<void> setAuthMode(String? mode) async {
    authMode = mode;
  }

  @override
  Future<void> setIcalUrl(String? value) async {}

  @override
  Future<void> setIncludeUngradedPractice(bool value) async {
    includeUngraded = value;
  }

  @override
  Future<void> setOnboardingCompleted(bool value) async {
    onboardingCompleted = value;
  }

  @override
  Future<void> setPrivateToken(String? value) async {}

  @override
  Future<void> setSiteUrl(String? value) async {}

  @override
  Future<void> setSyncIntervalHours(int hours) async {
    syncIntervalHours = hours;
  }

  @override
  Future<void> setWsToken(String? value) async {}
}

class _FakeBackgroundSyncService implements BackgroundSyncService {
  int? lastScheduledHours;
  bool cancelled = false;

  @override
  Future<void> cancelAll() async {
    cancelled = true;
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> schedulePeriodicSync(int intervalHours) async {
    lastScheduledHours = intervalHours;
  }
}

class _FakeScheduler implements NotificationSchedulerPort {
  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> cancelById(int id) async {}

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
  }) async {}
}

class _SpyNotificationService extends NotificationService {
  _SpyNotificationService(AppDatabase db)
      : super(db: db, scheduler: _FakeScheduler());

  int rescheduleCalls = 0;

  @override
  Future<void> rescheduleAllUpcomingNotifications({DateTime? now}) async {
    rescheduleCalls++;
    await super.rescheduleAllUpcomingNotifications(now: now);
  }
}

void main() {
  late AppDatabase db;
  late _FakeSecureStorage storage;
  late _FakeBackgroundSyncService backgroundSync;
  late _SpyNotificationService notificationService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = _FakeSecureStorage();
    backgroundSync = _FakeBackgroundSyncService();
    notificationService = _SpyNotificationService(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildHarness({
    required Widget child,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        secureStorageProvider.overrideWithValue(storage),
        backgroundSyncServiceProvider.overrideWithValue(backgroundSync),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: child,
      ),
    );
  }

  testWidgets('PermissionHealthCard renders permission statuses with icons',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PermissionHealthCard(
            statusLoader: () async => {
              PermissionHealthCard.notificationKey: true,
              PermissionHealthCard.exactAlarmKey: false,
              PermissionHealthCard.batteryOptimizationKey: true,
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Alarm tepat waktu'), findsOneWidget);
    expect(find.text('Bebas optimasi baterai'), findsOneWidget);
    expect(find.text('Aktif'), findsNWidgets(2));
    expect(find.text('Perlu izin'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(2));
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.text('Aktifkan'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });

  testWidgets(
      'SettingsScreen renders default reminder rules, adds custom rule, and toggles course visibility',
      (tester) async {
    await db.courseDao.upsertCourse(
      courseId: 101,
      fullname: 'Algoritma dan Pemrograman',
      shortname: 'IF101',
      updatedAt: DateTime.utc(2026, 12, 13, 10, 0),
    );
    await db.syncLogDao.insertLog(
      syncedAt: DateTime.utc(2026, 12, 13, 10, 0),
      status: 'SUCCESS',
      tasksFound: 4,
    );

    var signedOutCalled = false;

    await tester.pumpWidget(
      buildHarness(
        child: SettingsScreen(
          onReconnectSso: () {},
          onSwitchToIcal: () {},
          onSignedOut: () => signedOutCalled = true,
          permissionStatusLoader: () async => {
            PermissionHealthCard.notificationKey: true,
            PermissionHealthCard.exactAlarmKey: true,
            PermissionHealthCard.batteryOptimizationKey: true,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default 3 seeded reminder rules render.
    expect(find.text('H-1 Hari'), findsOneWidget);
    expect(find.text('H-3 Jam'), findsOneWidget);
    expect(find.text('H-30 Menit'), findsOneWidget);

    // Add a custom reminder rule: 2 Hari -> H-2 Hari (2880 minutes).
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '2');
    await tester.tap(find.text('Hari'));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('H-2 Hari'), findsOneWidget);
    final rules = await db.reminderDao.getEnabledRules();
    expect(rules.any((r) => r.offsetMinutes == 2880 && r.label == 'H-2 Hari'),
        isTrue);
    expect(notificationService.rescheduleCalls, greaterThanOrEqualTo(1));

    // Scroll to course visibility section and toggle course hidden.
    final courseTile = find.widgetWithText(
      SwitchListTile,
      'Algoritma dan Pemrograman',
    );
    await tester.scrollUntilVisible(
      courseTile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(courseTile, findsOneWidget);
    await tester.tap(courseTile);
    await tester.pumpAndSettle();

    final hiddenIds = await db.courseDao.getHiddenCourseIds();
    expect(hiddenIds, contains(101));

    // Verify sync log & account section render and sign out clears state.
    final signOutButton = find.widgetWithText(OutlinedButton, 'Keluar');
    await tester.scrollUntilVisible(
      signOutButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('CeLOE API'), findsOneWidget);
    expect(find.text('4 tugas'), findsOneWidget);

    await tester.tap(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(storage.cleared, isTrue);
    expect(storage.onboardingCompleted, isFalse);
    expect(backgroundSync.cancelled, isTrue);
    expect(signedOutCalled, isTrue);

    // Dispose ProviderScope and flush Drift's zero-duration stream cleanup timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('SettingsScreen toggles and deletes reminder rules and sync settings',
      (tester) async {
    await tester.pumpWidget(
      buildHarness(
        child: SettingsScreen(
          onReconnectSso: () {},
          onSwitchToIcal: () {},
          onSignedOut: () {},
          permissionStatusLoader: () async => {
            PermissionHealthCard.notificationKey: false,
            PermissionHealthCard.exactAlarmKey: false,
            PermissionHealthCard.batteryOptimizationKey: false,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Toggle off H-1 Hari rule.
    final h1Row = find.ancestor(
      of: find.text('H-1 Hari'),
      matching: find.byType(Row),
    );
    await tester.scrollUntilVisible(
      h1Row.first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: h1Row.first, matching: find.byType(Switch)));
    await tester.pumpAndSettle();

    var enabledRules = await db.reminderDao.getEnabledRules();
    expect(enabledRules.any((r) => r.label == 'H-1 Hari'), isFalse);

    // Delete H-30 Menit rule.
    final h30Row = find.ancestor(
      of: find.text('H-30 Menit'),
      matching: find.byType(Row),
    );
    await tester.scrollUntilVisible(
      h30Row.first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: h30Row.first, matching: find.byType(IconButton)),
    );
    await tester.pumpAndSettle();
    expect(find.text('H-30 Menit'), findsNothing);
    expect(notificationService.rescheduleCalls, greaterThanOrEqualTo(2));

    // Toggle ungraded practice switch.
    final ungradedTile = find.widgetWithText(
      SwitchListTile,
      'Tampilkan latihan tanpa nilai',
    );
    await tester.scrollUntilVisible(
      ungradedTile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(ungradedTile);
    await tester.pumpAndSettle();
    expect(storage.includeUngraded, isTrue);

    // Dispose ProviderScope and flush Drift's zero-duration stream cleanup timers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
