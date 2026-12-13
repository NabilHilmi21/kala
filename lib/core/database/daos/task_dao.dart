import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'task_dao.g.dart';

/// Data access methods for synced LMS tasks and manual tasks.
@DriftAccessor(tables: [Tasks, Courses])
class TaskDao extends DatabaseAccessor<AppDatabase> with _$TaskDaoMixin {
  TaskDao(super.db);

  Expression<bool> _isNotHiddenCourse() {
    final hiddenCourseIds = selectOnly(courses)
      ..addColumns([courses.courseId])
      ..where(courses.isHidden.equals(true));
    return tasks.courseId.isNull() | tasks.courseId.isNotInQuery(hiddenCourseIds);
  }

  Stream<List<Task>> watchVisibleTasks() {
    return (select(tasks)
          ..where((t) => _isNotHiddenCourse())
          ..orderBy([
            (t) => OrderingTerm.asc(t.deadline),
            (t) => OrderingTerm.asc(t.localTargetDeadline),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .watch();
  }

  Stream<List<Task>> watchActiveTasks(DateTime now) {
    return (select(tasks)
          ..where(
            (t) =>
                _isNotHiddenCourse() &
                t.isCompleted.equals(false) &
                ((t.deadline.isNull() & t.localTargetDeadline.isNull()) |
                    t.deadline.isBiggerOrEqualValue(now) |
                    (t.deadline.isNull() &
                        t.localTargetDeadline.isBiggerOrEqualValue(now))),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.deadline)]))
        .watch();
  }

  Stream<List<Task>> watchOverdueTasks(DateTime now) {
    return (select(tasks)
          ..where(
            (t) =>
                _isNotHiddenCourse() &
                t.isCompleted.equals(false) &
                (t.deadline.isSmallerThanValue(now) |
                    (t.deadline.isNull() &
                        t.localTargetDeadline.isSmallerThanValue(now))),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.deadline)]))
        .watch();
  }

  Stream<List<Task>> watchCompletedTasks() {
    return (select(tasks)
          ..where((t) => _isNotHiddenCourse() & t.isCompleted.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<List<Task>> getUpcomingIncompleteUnmutedTasks() {
    return (select(tasks)
          ..where(
            (t) =>
                _isNotHiddenCourse() &
                t.isCompleted.equals(false) &
                t.isMuted.equals(false) &
                (t.deadline.isNotNull() | t.localTargetDeadline.isNotNull()),
          ))
        .get();
  }

  Stream<Task?> watchTaskById(int id) {
    return (select(tasks)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<Task?> getTaskById(int id) {
    return (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Task?> findByExternalUid(String uid) {
    return (select(tasks)..where((t) => t.externalUid.equals(uid)))
        .getSingleOrNull();
  }

  Future<Task> insertTask(TasksCompanion entry) {
    return into(tasks).insertReturning(entry);
  }

  Future<Task> updateTaskById(int id, TasksCompanion companion) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(companion);
    return (select(tasks)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<void> markCompleted(int id, bool completed) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        isCompleted: Value(completed),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> setMuted(int id, bool muted) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        isMuted: Value(muted),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> setLocalTargetDeadline(int id, DateTime? target) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        localTargetDeadline: Value(target),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> setCustomReminderOffsets(int id, List<int> offsets) async {
    final encoded = offsets.isEmpty ? null : offsets.join(',');
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        customReminderOffsets: Value(encoded),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> deleteTask(int id) {
    return (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  Future<List<int>> getTaskIdsForCourse(int courseId) async {
    final rows = await (select(tasks)
          ..where((t) => t.courseId.equals(courseId)))
        .get();
    return rows.map((t) => t.id).toList(growable: false);
  }

  Future<void> deleteSyncedTasksBySource(String source) {
    return (delete(tasks)..where((t) => t.source.equals(source))).go();
  }
}
