import 'package:drift/drift.dart';

/// Enrolled Moodle courses cached locally for filtering and visibility toggles.
class Courses extends Table {
  IntColumn get courseId => integer()();
  TextColumn get fullname => text()();
  TextColumn get shortname => text()();
  DateTimeColumn get endDate => dateTime().nullable()();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {courseId};
}

/// Synced LMS tasks, graded activities, and manual tasks.
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get externalUid => text().nullable().unique()();
  IntColumn get courseId => integer().nullable()();
  IntColumn get cmid => integer().nullable()();
  TextColumn get title => text()();
  TextColumn get courseName => text()();
  TextColumn get moduleType => text()();
  TextColumn get description => text().nullable()();
  TextColumn get activityUrl => text().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get localTargetDeadline => dateTime().nullable()();
  TextColumn get source => text()();
  BoolColumn get isGraded => boolean().withDefault(const Constant(true))();
  RealColumn get gradeMax => real().nullable()();
  RealColumn get gradeRaw => real().nullable()();
  TextColumn get lmsStatus => text().nullable()();
  TextColumn get lockReason => text().nullable()();
  TextColumn get customReminderOffsets => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isMuted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Global reminder offset rules applied to tasks with an effective deadline.
class ReminderRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get offsetMinutes => integer()();
  TextColumn get label => text()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
}

/// Exact alarms scheduled with the OS for pending task notifications.
class ScheduledNotifications extends Table {
  IntColumn get notificationId => integer()();
  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get scheduledTime => dateTime()();
  IntColumn get offsetMinutes => integer()();

  @override
  Set<Column<Object>> get primaryKey => {notificationId};
}

/// History of background and manual sync attempts.
class SyncLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get syncedAt => dateTime()();
  TextColumn get status => text()();
  IntColumn get tasksFound => integer().withDefault(const Constant(0))();
  TextColumn get errorMessage => text().nullable()();
}
