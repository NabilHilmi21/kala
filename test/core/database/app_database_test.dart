import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds three default reminder rules on creation', () async {
    final rules = await db.reminderDao.getEnabledRules();

    expect(rules.length, 3);
    expect(rules.map((r) => r.offsetMinutes).toList(), [1440, 180, 30]);
    expect(rules.map((r) => r.label).toList(), [
      'H-1 Hari',
      'H-3 Jam',
      'H-30 Menit',
    ]);
  });

  test('stores graded LMS task without due date (deadline is null)', () async {
    final now = DateTime.utc(2026, 12, 14, 0, 0);
    final inserted = await db.taskDao.insertTask(
      TasksCompanion.insert(
        externalUid: const Value('moodle:101:vpl:55'),
        courseId: const Value(101),
        cmid: const Value(500),
        title: 'Praktikum Modul 4 VPL',
        courseName: 'Algoritma Pemrograman',
        moduleType: 'vpl',
        source: 'API',
        deadline: const Value(null),
        isGraded: const Value(true),
        gradeMax: const Value(100),
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect(inserted.deadline, isNull);
    expect(inserted.moduleType, 'vpl');
    expect(inserted.isGraded, isTrue);

    final active = await db.taskDao.watchActiveTasks(now).first;
    expect(active.map((t) => t.id), contains(inserted.id));
  });

  test('cascades delete from tasks to scheduled_notifications', () async {
    final now = DateTime.utc(2026, 12, 14, 0, 0);
    final task = await db.taskDao.insertTask(
      TasksCompanion.insert(
        title: 'Kuis 1',
        courseName: 'Basis Data',
        moduleType: 'quiz',
        source: 'API',
        deadline: Value(now.add(const Duration(days: 2))),
        createdAt: now,
        updatedAt: now,
      ),
    );

    await db.reminderDao.replaceScheduledForTask(task.id, [
      ScheduledNotificationsCompanion.insert(
        notificationId: const Value(10001),
        taskId: task.id,
        scheduledTime: now.add(const Duration(days: 1)),
        offsetMinutes: 1440,
      ),
    ]);

    expect(await db.reminderDao.getScheduledForTask(task.id), hasLength(1));

    await db.taskDao.deleteTask(task.id);

    expect(await db.reminderDao.getScheduledForTask(task.id), isEmpty);
  });

  test('hides tasks belonging to a hidden course', () async {
    final now = DateTime.utc(2026, 12, 14, 0, 0);
    await db.courseDao.upsertCourse(
      courseId: 77,
      fullname: 'Kalkulus Lama',
      shortname: 'KAL-01',
      updatedAt: now,
    );
    await db.taskDao.insertTask(
      TasksCompanion.insert(
        externalUid: const Value('moodle:77:assign:9'),
        courseId: const Value(77),
        title: 'Tugas Lama',
        courseName: 'Kalkulus Lama',
        moduleType: 'assign',
        source: 'API',
        deadline: Value(now.add(const Duration(days: 1))),
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect(await db.taskDao.watchVisibleTasks().first, hasLength(1));

    await db.courseDao.setCourseHidden(77, true);
    expect(await db.taskDao.watchVisibleTasks().first, isEmpty);

    await db.courseDao.setCourseHidden(77, false);
    expect(await db.taskDao.watchVisibleTasks().first, hasLength(1));

    await db.clearUserData();
    expect(await db.taskDao.watchVisibleTasks().first, isEmpty);
    expect(await db.courseDao.watchAllCourses().first, isEmpty);
    expect(await db.reminderDao.getEnabledRules(), hasLength(3));
  });
}
