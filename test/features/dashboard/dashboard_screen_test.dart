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
import 'package:kala/core/theme/wave_pattern.dart';
import 'package:kala/features/dashboard/presentation/dashboard_screen.dart';
import 'package:kala/features/dashboard/presentation/widgets/task_card.dart';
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
      'groups active tasks into 4 urgency buckets and switches bottom NavigationBar tabs',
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

    expect(find.text('Kala'), findsOneWidget);
    expect(find.text('4 tugas aktif'), findsOneWidget);

    final navBar = find.byType(NavigationBar);
    expect(navBar, findsOneWidget);
    expect(
      find.descendant(of: navBar, matching: find.text('Tugas')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Terlewat')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Selesai')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.widgetWithText(FloatingActionButton, 'Tambah'), findsOneWidget);

    final listScrollable = find.descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    );

    expect(find.text('Kritis'), findsOneWidget);
    expect(find.text('Tugas Kritis'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Mendatang'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('Mendatang'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kuis Mendatang'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('Kuis Mendatang'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Nanti'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('Nanti'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('VPL Nanti'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('VPL Nanti'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tanpa tenggat'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('Tanpa tenggat'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Belum ada tenggat'),
      150,
      scrollable: listScrollable,
    );
    expect(find.text('Tugas Tanpa Tenggat'), findsOneWidget);
    expect(find.text('Belum ada tenggat'), findsOneWidget);

    // Switch to Terlewat tab.
    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Terlewat')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tugas Terlewat'), findsOneWidget);
    expect(find.text('Tugas Kritis'), findsNothing);

    // Switch to Selesai tab.
    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Selesai')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kuis Selesai'), findsOneWidget);
    expect(find.text('Tugas Terlewat'), findsNothing);

    await disposeTree(tester);
  });

  testWidgets('filters tasks by module type and course bottom sheet',
      (tester) async {
    final now = DateTime.now().toUtc();
    await db.courseDao.upsertCourse(
      courseId: 101,
      fullname: 'Pemrograman Mobile',
      shortname: 'PMO',
      updatedAt: now,
    );
    await db.courseDao.upsertCourse(
      courseId: 202,
      fullname: 'Basis Data',
      shortname: 'BDT',
      updatedAt: now,
    );

    await insertTask(
      title: 'Tugas Laporan Mingguan',
      courseId: 101,
      courseName: 'Pemrograman Mobile',
      moduleType: 'assign',
      deadline: now.add(const Duration(hours: 10)),
    );
    await insertTask(
      title: 'Kuis Evaluasi 1',
      courseId: 202,
      courseName: 'Basis Data',
      moduleType: 'quiz',
      deadline: now.add(const Duration(hours: 12)),
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Tugas Laporan Mingguan'), findsOneWidget);
    expect(find.text('Kuis Evaluasi 1'), findsOneWidget);

    // Filter by module type Kuis.
    await tester.tap(find.widgetWithText(FilterChip, 'Kuis'));
    await tester.pumpAndSettle();

    expect(find.text('Kuis Evaluasi 1'), findsOneWidget);
    expect(find.text('Tugas Laporan Mingguan'), findsNothing);

    // Reset module filter back to Semua.
    await tester.tap(find.widgetWithText(FilterChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Laporan Mingguan'), findsOneWidget);

    // Filter by course via bottom sheet.
    await tester.tap(find.widgetWithText(ActionChip, 'Mata kuliah'));
    await tester.pumpAndSettle();
    expect(find.text('Semua mata kuliah'), findsOneWidget);
    final courseOption = find.widgetWithText(ListTile, 'Basis Data');
    expect(courseOption, findsOneWidget);

    await tester.tap(courseOption);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ActionChip, 'BDT'), findsOneWidget);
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

    expect(find.text('1 tugas aktif'), findsOneWidget);
    expect(find.text('Tugas Struktur Data'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas'), findsOneWidget);
    expect(find.text('Semua beres'), findsOneWidget);
    expect(find.text('Tugas ditandai selesai.'), findsOneWidget);

    final navBar = find.byType(NavigationBar);
    await tester.tap(
      find.descendant(of: navBar, matching: find.text('Selesai')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tugas Struktur Data'), findsOneWidget);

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
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Login ulang'), findsOneWidget);

    await tester.tap(find.text('Login ulang'));
    await tester.pump();
    expect(reloginTapped, isTrue);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(retryTapped, isTrue);

    await disposeTree(tester);
  });

  testWidgets(
      'completes both featured dark wave card and regular white TaskCard without middle dots',
      (tester) async {
    final now = DateTime.now().toUtc();
    await insertTask(
      title: 'Tugas Hero Terdekat',
      courseName: 'Pemrograman Mobile',
      moduleType: 'assign',
      deadline: now.add(const Duration(hours: 5)),
    );
    await insertTask(
      title: 'Kuis Reguler',
      courseName: 'Basis Data',
      moduleType: 'quiz',
      deadline: now.add(const Duration(days: 2)),
    );

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // First task renders as dark wave hero card, second renders as white TaskCard.
    final featuredCard = find.byType(KalaWaveBackground);
    expect(featuredCard, findsOneWidget);
    expect(
      find.descendant(
        of: featuredCard,
        matching: find.text('Tugas Hero Terdekat'),
      ),
      findsOneWidget,
    );

    final regularCard = find.byType(TaskCard);
    expect(regularCard, findsOneWidget);
    expect(
      find.descendant(
        of: regularCard,
        matching: find.text('Kuis Reguler'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: regularCard,
        matching: find.text('Basis Data'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('·'), findsNothing);

    // Complete the regular white TaskCard first.
    await tester.tap(
      find.descendant(of: regularCard, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kuis Reguler'), findsNothing);
    expect(find.text('1 tugas aktif'), findsOneWidget);

    // Complete the featured dark wave hero card next.
    await tester.tap(
      find.descendant(of: featuredCard, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tugas Hero Terdekat'), findsNothing);
    expect(find.text('Semua beres'), findsOneWidget);

    final tasks = await db.select(db.tasks).get();
    expect(tasks, hasLength(2));
    expect(tasks.every((t) => t.isCompleted), isTrue);

    await disposeTree(tester);
  });
}
