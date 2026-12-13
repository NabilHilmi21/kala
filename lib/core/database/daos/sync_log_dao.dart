import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'sync_log_dao.g.dart';

/// Data access methods for sync history logs.
@DriftAccessor(tables: [SyncLogs])
class SyncLogDao extends DatabaseAccessor<AppDatabase> with _$SyncLogDaoMixin {
  SyncLogDao(super.db);

  Future<int> insertLog({
    required DateTime syncedAt,
    required String status,
    int tasksFound = 0,
    String? errorMessage,
  }) {
    return into(syncLogs).insert(
      SyncLogsCompanion.insert(
        syncedAt: syncedAt,
        status: status,
        tasksFound: Value(tasksFound),
        errorMessage: Value(errorMessage),
      ),
    );
  }

  Stream<List<SyncLog>> watchRecentLogs({int limit = 10}) {
    return (select(syncLogs)
          ..orderBy([(s) => OrderingTerm.desc(s.syncedAt)])
          ..limit(limit))
        .watch();
  }

  Future<SyncLog?> getLastLog() {
    return (select(syncLogs)
          ..orderBy([(s) => OrderingTerm.desc(s.syncedAt)])
          ..limit(1))
        .getSingleOrNull();
  }
}
