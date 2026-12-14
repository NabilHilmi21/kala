import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'reminder_dao.g.dart';

/// Data access methods for global reminder rules and scheduled OS notifications.
@DriftAccessor(tables: [ReminderRules, ScheduledNotifications])
class ReminderDao extends DatabaseAccessor<AppDatabase>
    with _$ReminderDaoMixin {
  ReminderDao(super.db);

  Stream<List<ReminderRule>> watchRules() {
    return (select(reminderRules)
          ..orderBy([(r) => OrderingTerm.desc(r.offsetMinutes)]))
        .watch();
  }

  Future<List<ReminderRule>> getEnabledRules() {
    return (select(reminderRules)
          ..where((r) => r.isEnabled.equals(true))
          ..orderBy([(r) => OrderingTerm.desc(r.offsetMinutes)]))
        .get();
  }

  Future<int> addRule(int offsetMinutes, String label) {
    return into(reminderRules).insert(
      ReminderRulesCompanion.insert(
        offsetMinutes: offsetMinutes,
        label: label,
      ),
    );
  }

  Future<void> toggleRule(int id, bool enabled) async {
    await (update(reminderRules)..where((r) => r.id.equals(id))).write(
      ReminderRulesCompanion(isEnabled: Value(enabled)),
    );
  }

  Future<int> deleteRule(int id) {
    return (delete(reminderRules)..where((r) => r.id.equals(id))).go();
  }

  Future<List<ScheduledNotification>> getScheduledForTask(int taskId) {
    return (select(scheduledNotifications)
          ..where((n) => n.taskId.equals(taskId)))
        .get();
  }

  Future<Set<int>> getScheduledTaskIds() async {
    final query = selectOnly(scheduledNotifications, distinct: true)
      ..addColumns([scheduledNotifications.taskId]);
    final rows = await query.get();
    return rows
        .map((row) => row.read(scheduledNotifications.taskId))
        .whereType<int>()
        .toSet();
  }

  Future<List<ScheduledNotification>> getAllUpcomingScheduled(DateTime now) {
    return (select(scheduledNotifications)
          ..where((n) => n.scheduledTime.isBiggerThanValue(now))
          ..orderBy([(n) => OrderingTerm.asc(n.scheduledTime)]))
        .get();
  }

  Future<void> replaceScheduledForTask(
    int taskId,
    List<ScheduledNotificationsCompanion> entries,
  ) async {
    await transaction(() async {
      await (delete(scheduledNotifications)
            ..where((n) => n.taskId.equals(taskId)))
          .go();
      if (entries.isNotEmpty) {
        await batch((b) {
          b.insertAll(scheduledNotifications, entries);
        });
      }
    });
  }

  Future<void> deleteScheduledForTask(int taskId) async {
    await (delete(scheduledNotifications)
          ..where((n) => n.taskId.equals(taskId)))
        .go();
  }
}
