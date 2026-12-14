import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';
import 'package:kala/core/providers/app_providers.dart';
import 'package:kala/core/services/notification_service.dart';
import 'package:kala/core/theme/app_theme.dart';
import 'package:kala/features/manual_task/presentation/manual_task_form_screen.dart';
import 'package:kala/features/task_detail/presentation/task_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

class _FakeScheduler implements NotificationSchedulerPort {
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
  }

  @override
  Future<void> cancelAll() async {}
}

class _SpyNotificationService extends NotificationService {
  _SpyNotificationService({required super.db})
      : super(scheduler: _FakeScheduler());

  final List<Task> scheduledTasks = [];
  final List<int> cancelledTaskIds = [];

  @override
  Future<void> scheduleNotificationsForTask(
    Task task, {
    DateTime? now,
    List<ReminderRule>? preloadedRules,
  }) async {
    scheduledTasks.add(task);
    await super.scheduleNotificationsForTask(
      task,
      now: now,
      preloadedRules: preloadedRules,
    );
  }

  @override
  Future<void> cancelNotificationsForTask(int taskId) async {
    cancelledTaskIds.add(taskId);
    await super.cancelNotificationsForTask(taskId);
  }
}

void main() {
  late AppDatabase db;
  late _SpyNotificationService notifications;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    notifications = _SpyNotificationService(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.dragUntilVisible(
      finder,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
  }

  Future<void> cleanupTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Widget buildTestApp(Widget home) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: home,
      ),
    );
  }

  group('ManualTaskFormScreen', () {
    testWidgets('blocks empty title and saves manual task into Drift',
        (tester) async {
      final now = DateTime.now().toUtc();
      await db.courseDao.upsertCourse(
        courseId: 10,
        fullname: 'Struktur Data',
        shortname: 'STD',
        updatedAt: now,
      );

      await tester.pumpWidget(
        buildTestApp(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManualTaskFormScreen(),
                      ),
                    );
                  },
                  child: const Text('Buka Form'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      // Empty title should fail validation.
      final saveButton = find.text('Simpan tugas');
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Judul tugas wajib diisi'), findsOneWidget);
      expect(await db.select(db.tasks).get(), isEmpty);
      expect(notifications.scheduledTasks, isEmpty);

      // Fill title, tap course suggestion chip, fill notes, and save.
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Laporan Praktikum 4',
      );
      await tester.tap(find.widgetWithText(ActionChip, 'Struktur Data'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'Bawa laptop dan kabel LAN',
      );

      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Screen popped back to opener.
      expect(find.text('Buka Form'), findsOneWidget);

      final tasks = await db.select(db.tasks).get();
      expect(tasks, hasLength(1));
      final saved = tasks.first;
      expect(saved.title, 'Laporan Praktikum 4');
      expect(saved.courseName, 'Struktur Data');
      expect(saved.description, 'Bawa laptop dan kabel LAN');
      expect(saved.source, 'MANUAL');
      expect(saved.moduleType, 'custom');
      expect(saved.isGraded, isFalse);
      expect(saved.deadline, isNotNull);

      expect(notifications.scheduledTasks, hasLength(1));
      expect(notifications.scheduledTasks.first.id, saved.id);
      await cleanupTree(tester);
    });
  });

  group('TaskDetailScreen', () {
    testWidgets(
        'displays graded task info, toggles completion, and toggles mute',
        (tester) async {
      final now = DateTime.now().toUtc();
      final task = await db.taskDao.insertTask(
        TasksCompanion.insert(
          externalUid: const Value('moodle:202:quiz:88'),
          courseId: const Value(202),
          title: 'Kuis Evaluasi Tengah Semester',
          courseName: 'Pemrograman Berorientasi Objek',
          moduleType: 'quiz',
          description: const Value(
            'Kerjakan tugas ini sebelum batas waktu.',
          ),
          activityUrl: const Value('https://lms.telkomuniversity.ac.id/mod/quiz/view.php?id=88'),
          deadline: Value(now.add(const Duration(days: 2))),
          source: 'API',
          isGraded: const Value(true),
          gradeMax: const Value(100),
          gradeRaw: const Value(88),
          lmsStatus: const Value('graded'),
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        buildTestApp(TaskDetailScreen(taskId: task.id)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pemrograman Berorientasi Objek'), findsOneWidget);
      expect(find.text('Kuis'), findsOneWidget);
      expect(find.text('Kuis Evaluasi Tengah Semester'), findsOneWidget);
      expect(find.text('Sudah dinilai'), findsOneWidget);
      expect(find.text('88 / 100'), findsOneWidget);
      expect(
        find.text('Kerjakan tugas ini sebelum batas waktu.'),
        findsOneWidget,
      );

      // Default global rules should render.
      await scrollTo(tester, find.text('H-1 Hari'));
      expect(find.text('H-1 Hari'), findsOneWidget);
      expect(find.text('H-3 Jam'), findsOneWidget);
      expect(find.text('H-30 Menit'), findsOneWidget);

      // Toggle mute switch -> cancels alarms.
      final muteSwitch = find.byType(Switch);
      await scrollTo(tester, muteSwitch);
      await tester.tap(muteSwitch);
      await tester.pumpAndSettle();

      var updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.isMuted, isTrue);
      expect(notifications.cancelledTaskIds, contains(task.id));

      // Unmute -> reschedules alarms.
      await tester.tap(muteSwitch);
      await tester.pumpAndSettle();

      updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.isMuted, isFalse);
      expect(notifications.scheduledTasks.map((t) => t.id), contains(task.id));

      // Sticky bottom bar: Buka di CeLOE renders for valid HTTPS URL without scrolling.
      expect(find.text('Buka di CeLOE'), findsOneWidget);

      // Toggle "Tandai selesai" in sticky bottom bar -> marks completed and cancels alarms.
      final completeButton = find.text('Tandai selesai');
      expect(completeButton, findsOneWidget);
      await tester.tap(completeButton);
      await tester.pumpAndSettle();

      updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.isCompleted, isTrue);
      expect(find.text('Buka kembali'), findsOneWidget);
      expect(
        notifications.cancelledTaskIds.where((id) => id == task.id).length,
        greaterThanOrEqualTo(2),
      );

      // Reopen task -> marks incomplete and reschedules alarms.
      final reopenButton = find.text('Buka kembali');
      await tester.tap(reopenButton);
      await tester.pumpAndSettle();

      updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.isCompleted, isFalse);
      expect(find.text('Tandai selesai'), findsOneWidget);
      await cleanupTree(tester);
    });

    testWidgets(
        'adds and deletes custom reminder offset and shows lock reason',
        (tester) async {
      final now = DateTime.now().toUtc();
      final task = await db.taskDao.insertTask(
        TasksCompanion.insert(
          externalUid: const Value('moodle:303:vpl:12'),
          courseId: const Value(303),
          title: 'VPL Modul 6',
          courseName: 'Algoritma Lanjut',
          moduleType: 'vpl',
          activityUrl: const Value('http://insecure.example.com/vpl'),
          deadline: Value(now.add(const Duration(days: 3))),
          source: 'API',
          isGraded: const Value(true),
          gradeMax: const Value(100),
          lmsStatus: const Value('locked'),
          lockReason: const Value('Selesaikan Modul 5 terlebih dahulu.'),
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        buildTestApp(TaskDetailScreen(taskId: task.id)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Terkunci prasyarat'), findsOneWidget);
      expect(find.text('Maks 100'), findsOneWidget);
      expect(
        find.text('Selesaikan Modul 5 terlebih dahulu.'),
        findsOneWidget,
      );
      // Non-https URL must not display "Buka di CeLOE".
      expect(find.text('Buka di CeLOE'), findsNothing);

      final addReminderButton = find.text('Tambah pengingat');
      await scrollTo(tester, addReminderButton);
      await tester.tap(addReminderButton);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '2');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Jam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      var updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.customReminderOffsets, '120');
      expect(find.text('H-2 Jam'), findsOneWidget);

      // Delete the custom reminder chip.
      final chipDeleteIcon = find.descendant(
        of: find.widgetWithText(InputChip, 'H-2 Jam'),
        matching: find.byIcon(Icons.close),
      );
      await scrollTo(tester, chipDeleteIcon);
      await tester.tap(chipDeleteIcon);
      await tester.pumpAndSettle();

      updated = await db.taskDao.getTaskById(task.id);
      expect(updated?.customReminderOffsets, isNull);
      expect(find.text('H-2 Jam'), findsNothing);
      await cleanupTree(tester);
    });

    testWidgets(
        'clears local target deadline and deletes manual task via dialog',
        (tester) async {
      final now = DateTime.now().toUtc();
      final manualTask = await db.taskDao.insertTask(
        TasksCompanion.insert(
          title: 'Tugas Mandiri',
          courseName: 'Jaringan Komputer',
          moduleType: 'custom',
          source: 'MANUAL',
          isGraded: const Value(false),
          deadline: const Value(null),
          localTargetDeadline: Value(now.add(const Duration(days: 2))),
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => TaskDetailScreen(taskId: manualTask.id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Atur target pribadi'), findsOneWidget);
      expect(find.byTooltip('Ubah tugas'), findsOneWidget);
      expect(find.byTooltip('Hapus tugas'), findsOneWidget);

      final clearTargetButton = find.widgetWithText(TextButton, 'Hapus target');
      await scrollTo(tester, clearTargetButton);
      await tester.tap(clearTargetButton);
      await tester.pumpAndSettle();

      var updated = await db.taskDao.getTaskById(manualTask.id);
      expect(updated?.localTargetDeadline, isNull);
      expect(notifications.cancelledTaskIds, contains(manualTask.id));

      await tester.tap(find.byTooltip('Hapus tugas'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus tugas?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(await db.taskDao.getTaskById(manualTask.id), isNull);
      await cleanupTree(tester);
    });
  });
}
