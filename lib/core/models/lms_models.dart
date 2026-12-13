import 'package:flutter/foundation.dart';

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool _asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

DateTime? _epochSecondsToUtc(int? seconds) {
  if (seconds == null || seconds <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
}

/// Enrolled Moodle course returned by `core_enrol_get_users_courses`.
@immutable
class LmsCourse {
  const LmsCourse({
    required this.courseId,
    required this.fullname,
    required this.shortname,
    this.endDate,
  });

  factory LmsCourse.fromJson(Map<String, dynamic> json) {
    return LmsCourse(
      courseId: _asInt(json['id']) ?? 0,
      fullname: (json['fullname'] as String? ?? '').trim(),
      shortname: (json['shortname'] as String? ?? '').trim(),
      endDate: _epochSecondsToUtc(_asInt(json['enddate'])),
    );
  }

  final int courseId;
  final String fullname;
  final String shortname;
  final DateTime? endDate;
}

/// Gradebook item returned by `gradereport_user_get_grade_items`.
@immutable
class LmsGradeItem {
  const LmsGradeItem({
    required this.id,
    this.itemName,
    required this.itemType,
    this.itemModule,
    this.itemInstance,
    this.itemNumber,
    this.cmid,
    this.gradeMax,
    this.gradeRaw,
    this.locked = false,
  });

  factory LmsGradeItem.fromJson(Map<String, dynamic> json) {
    return LmsGradeItem(
      id: _asInt(json['id']) ?? 0,
      itemName: json['itemname'] as String?,
      itemType: (json['itemtype'] as String? ?? '').trim(),
      itemModule: (json['itemmodule'] as String?)?.trim(),
      itemInstance: _asInt(json['iteminstance']),
      itemNumber: _asInt(json['itemnumber']),
      cmid: _asInt(json['cmid']),
      gradeMax: _asDouble(json['grademax']),
      gradeRaw: _asDouble(json['graderaw']),
      locked: _asBool(json['locked']),
    );
  }

  final int id;
  final String? itemName;
  final String itemType;
  final String? itemModule;
  final int? itemInstance;
  final int? itemNumber;
  final int? cmid;
  final double? gradeMax;
  final double? gradeRaw;
  final bool locked;
}

/// Date entry inside a Moodle course module's `dates` list.
@immutable
class LmsModuleDate {
  const LmsModuleDate({
    required this.label,
    required this.timestamp,
    this.dataId,
  });

  factory LmsModuleDate.fromJson(Map<String, dynamic> json) {
    return LmsModuleDate(
      label: (json['label'] as String? ?? '').trim(),
      timestamp: _asInt(json['timestamp']) ?? 0,
      dataId: (json['dataid'] as String?)?.trim(),
    );
  }

  final String label;
  final int timestamp;
  final String? dataId;

  DateTime? get dateTime => _epochSecondsToUtc(timestamp);
}

/// Course module entry returned by `core_course_get_contents`.
@immutable
class LmsCourseModule {
  const LmsCourseModule({
    required this.id,
    required this.modName,
    this.instance,
    required this.name,
    this.url,
    this.description,
    this.userVisible = true,
    this.availabilityInfo,
    this.dates = const [],
    this.completion,
    this.completionDataState,
  });

  factory LmsCourseModule.fromJson(Map<String, dynamic> json) {
    final rawDates = json['dates'];
    final parsedDates = <LmsModuleDate>[];
    if (rawDates is List) {
      for (final entry in rawDates) {
        if (entry is Map<String, dynamic>) {
          parsedDates.add(LmsModuleDate.fromJson(entry));
        }
      }
    }

    int? completionState;
    final completionData = json['completiondata'];
    if (completionData is Map<String, dynamic>) {
      completionState = _asInt(completionData['state']);
    }

    return LmsCourseModule(
      id: _asInt(json['id']) ?? 0,
      modName: (json['modname'] as String? ?? '').trim(),
      instance: _asInt(json['instance']),
      name: (json['name'] as String? ?? '').trim(),
      url: json['url'] as String?,
      description: json['description'] as String?,
      userVisible: _asBool(json['uservisible'], fallback: true),
      availabilityInfo: json['availabilityinfo'] as String?,
      dates: List.unmodifiable(parsedDates),
      completion: _asInt(json['completion']),
      completionDataState: completionState,
    );
  }

  /// Course module ID (`cmid`).
  final int id;
  final String modName;
  final int? instance;
  final String name;
  final String? url;
  final String? description;
  final bool userVisible;
  final String? availabilityInfo;
  final List<LmsModuleDate> dates;
  final int? completion;
  final int? completionDataState;
}

/// Assignment detail combined from `mod_assign_get_assignments` and submission status.
@immutable
class LmsAssignDetail {
  const LmsAssignDetail({
    required this.id,
    required this.cmid,
    required this.courseId,
    required this.name,
    this.intro,
    this.dueDate = 0,
    this.cutoffDate = 0,
    this.grade,
    this.isSubmitted = false,
    this.submissionStatus,
  });

  factory LmsAssignDetail.fromJson(
    Map<String, dynamic> json, {
    bool isSubmitted = false,
    String? submissionStatus,
  }) {
    return LmsAssignDetail(
      id: _asInt(json['id']) ?? 0,
      cmid: _asInt(json['cmid']) ?? 0,
      courseId: _asInt(json['course']) ?? 0,
      name: (json['name'] as String? ?? '').trim(),
      intro: json['intro'] as String?,
      dueDate: _asInt(json['duedate']) ?? 0,
      cutoffDate: _asInt(json['cutoffdate']) ?? 0,
      grade: _asDouble(json['grade']),
      isSubmitted: isSubmitted,
      submissionStatus: submissionStatus,
    );
  }

  final int id;
  final int cmid;
  final int courseId;
  final String name;
  final String? intro;
  final int dueDate;
  final int cutoffDate;
  final double? grade;
  final bool isSubmitted;
  final String? submissionStatus;
}

/// Quiz detail combined from `mod_quiz_get_quizzes_by_courses` and user attempts.
@immutable
class LmsQuizDetail {
  const LmsQuizDetail({
    required this.id,
    required this.cmid,
    required this.courseId,
    required this.name,
    this.intro,
    this.timeOpen = 0,
    this.timeClose = 0,
    this.grade,
    this.isFinished = false,
    this.attemptState,
  });

  factory LmsQuizDetail.fromJson(
    Map<String, dynamic> json, {
    bool isFinished = false,
    String? attemptState,
  }) {
    return LmsQuizDetail(
      id: _asInt(json['id']) ?? 0,
      cmid: _asInt(json['coursemodule']) ?? _asInt(json['cmid']) ?? 0,
      courseId: _asInt(json['course']) ?? 0,
      name: (json['name'] as String? ?? '').trim(),
      intro: json['intro'] as String?,
      timeOpen: _asInt(json['timeopen']) ?? 0,
      timeClose: _asInt(json['timeclose']) ?? 0,
      grade: _asDouble(json['grade']),
      isFinished: isFinished,
      attemptState: attemptState,
    );
  }

  final int id;
  final int cmid;
  final int courseId;
  final String name;
  final String? intro;
  final int timeOpen;
  final int timeClose;
  final double? grade;
  final bool isFinished;
  final String? attemptState;
}

/// Activity completion status from `core_completion_get_activities_completion_status`.
@immutable
class LmsCompletionState {
  const LmsCompletionState({
    required this.cmid,
    this.modName,
    this.instance,
    required this.state,
  });

  factory LmsCompletionState.fromJson(Map<String, dynamic> json) {
    return LmsCompletionState(
      cmid: _asInt(json['cmid']) ?? 0,
      modName: (json['modname'] as String?)?.trim(),
      instance: _asInt(json['instance']),
      state: _asInt(json['state']) ?? 0,
    );
  }

  final int cmid;
  final String? modName;
  final int? instance;

  /// Moodle completion states: 0 = incomplete, 1 = complete, 2 = complete_pass, 3 = complete_fail.
  final int state;

  bool get isCompleted => state == 1 || state == 2;
}

/// Calendar action event from `core_calendar_get_action_events_by_courses`.
@immutable
class LmsCalendarEvent {
  const LmsCalendarEvent({
    required this.id,
    required this.name,
    this.description,
    this.courseId,
    this.moduleName,
    this.instance,
    this.cmid,
    this.timeStart = 0,
    this.timeDuration = 0,
    this.eventType,
    this.url,
  });

  factory LmsCalendarEvent.fromJson(Map<String, dynamic> json) {
    int? parsedCourseId = _asInt(json['courseid']);
    final courseMap = json['course'];
    if (parsedCourseId == null && courseMap is Map<String, dynamic>) {
      parsedCourseId = _asInt(courseMap['id']);
    }

    return LmsCalendarEvent(
      id: _asInt(json['id']) ?? 0,
      name: (json['name'] as String? ?? '').trim(),
      description: json['description'] as String?,
      courseId: parsedCourseId,
      moduleName: (json['modulename'] as String?)?.trim(),
      instance: _asInt(json['instance']),
      cmid: _asInt(json['cmid']),
      timeStart: _asInt(json['timestart']) ?? 0,
      timeDuration: _asInt(json['timeduration']) ?? 0,
      eventType: (json['eventtype'] as String?)?.trim(),
      url: json['url'] as String?,
    );
  }

  final int id;
  final String name;
  final String? description;
  final int? courseId;
  final String? moduleName;
  final int? instance;
  final int? cmid;
  final int timeStart;
  final int timeDuration;
  final String? eventType;
  final String? url;

  DateTime? get startDateTime => _epochSecondsToUtc(timeStart);
}

/// Aggregated Moodle payload for a single course prior to filtering.
@immutable
class LmsSyncPayload {
  const LmsSyncPayload({
    required this.course,
    this.gradeItems = const [],
    this.modules = const [],
    this.assignments = const [],
    this.quizzes = const [],
    this.completionStates = const [],
    this.calendarEvents = const [],
  });

  final LmsCourse course;
  final List<LmsGradeItem> gradeItems;
  final List<LmsCourseModule> modules;
  final List<LmsAssignDetail> assignments;
  final List<LmsQuizDetail> quizzes;
  final List<LmsCompletionState> completionStates;
  final List<LmsCalendarEvent> calendarEvents;
}

/// Filtered task candidate ready to be upserted into the local `tasks` table.
@immutable
class SyncedTaskCandidate {
  const SyncedTaskCandidate({
    required this.externalUid,
    required this.courseId,
    this.cmid,
    required this.title,
    required this.courseName,
    required this.moduleType,
    this.description,
    this.activityUrl,
    this.deadline,
    this.source = 'API',
    required this.isGraded,
    this.gradeMax,
    this.gradeRaw,
    required this.lmsStatus,
    this.lockReason,
    required this.isAutoCompleted,
  });

  final String externalUid;
  final int courseId;
  final int? cmid;
  final String title;
  final String courseName;
  final String moduleType;
  final String? description;
  final String? activityUrl;
  final DateTime? deadline;
  final String source;
  final bool isGraded;
  final double? gradeMax;
  final double? gradeRaw;
  final String lmsStatus;
  final String? lockReason;
  final bool isAutoCompleted;
}
