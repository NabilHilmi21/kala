import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/providers/app_providers.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:kala/core/services/sync_repository.dart';
import 'package:kala/core/theme/app_theme.dart';
import 'package:kala/features/dashboard/presentation/dashboard_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/timezone.dart' as tz;

class MockSyncRepository extends Mock implements SyncRepository {}

class _FakeNotificationScheduler implements NotificationSchedulerPort {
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
  }) async {}

  @override
  Future<void> cancelById(int id) async {
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {}
}

void main() {
  late AppDatabase db;
  late MockSyncRepository mockSyncRepo;
  late _FakeNotificationScheduler scheduler;
  late NotificationService notificationService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    mockSyncRepo = MockSyncRepository();
    scheduler = _FakeNotificationScheduler();
    notificationService = NotificationService(db: db, scheduler: scheduler);

    when(() => mockSyncRepo.syncNow()).thenAnswer((_) async => 0);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> disposeTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  }

  Widget buildTestApp({
    ValueChanged<int>? onOpenTask,
    VoidCallback? onAddManualTask,
    VoidCallback? onOpenSettings,
    VoidCallback? onReloginSso,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        syncRepositoryProvider.overrideWithValue(mockSyncRepo),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: DashboardScreen(
          onOpenTask: onOpenTask ?? (_) {},
          onAddManualTask: onAddManualTask ?? () {},
          onOpenSettings: onOpenSettings ?? () {},
          onReloginSso: onReloginSso ?? () {},
        ),
      ),
    );
  }

  Future<void> insertTask({
    required String title,
    String courseName = 'Pemrograman Mobile',
    int? courseId = 101,
    String moduleType = 'assign',
    DateTime? deadline,
    DateTime? localTargetDeadline,
    bool isCompleted = false,
    bool isGraded = true,
    double? gradeMax = 100,
    double? gradeRaw,
    String? lmsStatus = 'pending',
    String? lockReason,
  }) async {
    final now = DateTime.now().toUtc();
    await db.taskDao.insertTask(
      TasksCompanion.insert(
        courseId: Value(courseId),
        title: title,
        courseName: courseName,
        moduleType: moduleType,
        deadline: Value(deadline?.toUtc()),
        localTargetDeadline: Value(localTargetDeadline?.toUtc()),
        source: 'API',
        isGraded: Value(isGraded),
        gradeMax: Value(gradeMax),
        gradeRaw: Value(gradeRaw),
        lmsStatus: Value(lmsStatus),
        lockReason: Value(lockReason),
        isCompleted: Value(isCompleted),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  testWidgets(
      'groups active tasks into 4 urgency buckets and shows Terlewat & Selesai tabs',
      (tester) async {
    final now = DateTime.now().toUtc();
    await db.courseDao.upsertCourse(
      courseId: 101,
      fullname: 'Pemrograman Mobile',
      shortname: 'PMO',
      updatedAt: now,
    );

    await insertTask(
      title: 'Tugas Kritis',
      deadline: now.add(const Duration(hours: 6)),
    );
    await insertTask(
      title: 'Kuis Mendatang',
      moduleType: 'quiz',
      deadline: now.add(const Duration(days: 2)),
    );
    await insertTask(
      title: 'VPL Nanti',
      moduleType: 'vpl',
      deadline: now.add(const Duration(days: 6)),
    );
    await insertTask(
      title: 'Tugas Tanpa Tenggat',
      deadline: null,
    );
    await insertTask(
      title: 'Tugas Terlewat',
      deadline: now.subtract(const Duration(hours: 4)),
    );
    await insertTask(
      title: 'Kuis Selesai',
      moduleType: 'quiz',
      deadline: now.add(const Duration(days: 1)),
      isCompleted: true,
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Aktif (4)'), findsOneWidget);
    expect(find.text('Terlewat (1)'), findsOneWidget);
    expect(find.text('Selesai (1)'), findsOneWidget);

    final listScrollable = find.descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    );

    expect(find.text('Kritis (< 24 jam)'), findsOneWidget);
    expect(find.text('Tugas Kritis'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Mendatang (1 sampai 3 hari)'),
      200,
      scrollable: listScrollable,
    );
    expect(find.text('Mendatang (1 sampai 3 hari)'), findsOneWidget);
    expect(find.text('Kuis Mendatang'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('VPL Nanti'),
      200,
      scrollable: listScrollable,
    );
    expect(find.text('Nanti (> 3 hari)'), findsOneWidget);
    expect(find.text('VPL Nanti'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Belum ada tenggat dari dosen'),
      200,
      scrollable: listScrollable,
    );
    expect(find.text('Tanpa Tenggat'), findsWidgets);
    expect(find.text('Tugas Tanpa Tenggat'), findsOneWidget);
    expect(find.text('Belum ada tenggat dari dosen'), findsOneWidget);

    // Switch to Terlewat tab.
    await tester.tap(find.text('Terlewat (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Terlewat'), findsOneWidget);
    expect(find.text('Tugas Kritis'), findsNothing);

    // Switch to Selesai tab.
    await tester.tap(find.text('Selesai (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kuis Selesai'), findsOneWidget);
    expect(find.text('Tugas Terlewat'), findsNothing);

    await disposeTree(tester);
  });

  testWidgets('filters tasks accurately by module type Kuis', (tester) async {
    final now = DateTime.now().toUtc();
    await insertTask(
      title: 'Tugas Laporan Mingguan',
      moduleType: 'assign',
      deadline: now.add(const Duration(hours: 10)),
    );
    await insertTask(
      title: 'Kuis Evaluasi 1',
      moduleType: 'quiz',
      deadline: now.add(const Duration(hours: 12)),
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Tugas Laporan Mingguan'), findsOneWidget);
    expect(find.text('Kuis Evaluasi 1'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Kuis'));
    await tester.pumpAndSettle();

    expect(find.text('Aktif (1)'), findsOneWidget);
    expect(find.text('Kuis Evaluasi 1'), findsOneWidget);
    expect(find.text('Tugas Laporan Mingguan'), findsNothing);

    await disposeTree(tester);
  });

  testWidgets('tapping completion checkbox marks task completed in database',
      (tester) async {
    final now = DateTime.now().toUtc();
    await insertTask(
      title: 'Tugas Struktur Data',
      moduleType: 'assign',
      deadline: now.add(const Duration(hours: 8)),
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Aktif (1)'), findsOneWidget);
    expect(find.text('Selesai (0)'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Aktif (0)'), findsOneWidget);
    expect(find.text('Selesai (1)'), findsOneWidget);
    expect(find.text('Tugas ditandai selesai.'), findsOneWidget);

    final tasks = await db.select(db.tasks).get();
    expect(tasks, hasLength(1));
    expect(tasks.first.isCompleted, isTrue);

    await disposeTree(tester);
  });

  testWidgets('displays SyncStatusBanner with SSO relogin on token error',
      (tester) async {
    var reloginTapped = false;
    var retryTapped = false;
    when(() => mockSyncRepo.syncNow()).thenAnswer((_) async {
      retryTapped = true;
      return 1;
    });

    await db.syncLogDao.insertLog(
      syncedAt: DateTime.now().toUtc(),
      status: 'FAILED',
      errorMessage: 'Token SSO kedaluwarsa (401)',
    );

    await tester.pumpWidget(
      buildTestApp(onReloginSso: () => reloginTapped = true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Token SSO kedaluwarsa (401)'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('Login ulang SSO'), findsOneWidget);

    await tester.tap(find.text('Login ulang SSO'));
    await tester.pump();
    expect(reloginTapped, isTrue);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(retryTapped, isTrue);

    await disposeTree(tester);
  });
}
