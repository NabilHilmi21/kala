import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'daos/course_dao.dart';
import 'daos/reminder_dao.dart';
import 'daos/sync_log_dao.dart';
import 'daos/task_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local SQLite database powering Kala offline-first storage and alarm tracking.
@DriftDatabase(
  tables: [Courses, Tasks, ReminderRules, ScheduledNotifications, SyncLogs],
  daos: [CourseDao, TaskDao, ReminderDao, SyncLogDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON;');
      },
      onCreate: (m) async {
        await m.createAll();
        await batch((b) {
          b.insertAll(reminderRules, [
            ReminderRulesCompanion.insert(
              offsetMinutes: 1440,
              label: 'H-1 Hari',
            ),
            ReminderRulesCompanion.insert(
              offsetMinutes: 180,
              label: 'H-3 Jam',
            ),
            ReminderRulesCompanion.insert(
              offsetMinutes: 30,
              label: 'H-30 Menit',
            ),
          ]);
        });
      },
    );
  }

  /// Removes all user-scoped LMS and manual records while keeping global reminder rules.
  Future<void> clearUserData() async {
    await transaction(() async {
      await delete(scheduledNotifications).go();
      await delete(tasks).go();
      await delete(courses).go();
      await delete(syncLogs).go();
    });
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'kala_db',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
