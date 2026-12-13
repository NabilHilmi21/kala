import '../models/lms_models.dart';

/// Filters Moodle course payloads to remove passive materials and build
/// normalized task candidates for local persistence and alarm scheduling.
class TaskFilterEngine {
  const TaskFilterEngine();

  /// Passive Moodle module types that must never appear as tasks.
  static const Set<String> materialBlacklist = {
    'resource',
    'folder',
    'page',
    'url',
    'book',
    'label',
    'subsection',
  };

  /// Assessment module types eligible when [includeUngradedPractice] is enabled.
  static const Set<String> practiceAssessments = {
    'assign',
    'quiz',
    'vpl',
    'workshop',
  };

  static const Set<String> _dueDateIds = {
    'duedate',
    'due',
    'timeclose',
    'close',
    'submissionend',
    'assessmentend',
    'timedue',
  };

  static const Set<String> _openEventTypes = {
    'open',
    'timeopen',
    'allowsubmissionsfromdate',
  };

  static const Set<String> _preferredDueEventTypes = {
    'due',
    'close',
    'duedate',
    'timeclose',
  };

  static final RegExp _blockBreakPattern = RegExp(
    r'<\s*br\s*/?>|</\s*(?:p|div|li|tr|h[1-6])\s*>',
    caseSensitive: false,
  );
  static final RegExp _htmlTagPattern = RegExp(r'<[^>]+>');
  static final RegExp _numericEntityPattern = RegExp(r'&#(\d+);');
  static final RegExp _hexEntityPattern = RegExp(r'&#x([0-9a-fA-F]+);');
  static final RegExp _horizontalSpacesPattern = RegExp(r'[ \t]+');

  /// Filters and builds task candidates across multiple course payloads.
  List<SyncedTaskCandidate> filterAndBuildAll(
    List<LmsSyncPayload> payloads, {
    bool includeUngradedPractice = false,
  }) {
    return [
      for (final payload in payloads)
        ...filterAndBuildTasks(
          payload,
          includeUngradedPractice: includeUngradedPractice,
        ),
    ];
  }

  /// Filters passive materials out of [payload] and emits [SyncedTaskCandidate]s
  /// for every graded activity (`grademax > 0`), manual gradebook item, and
  /// (when [includeUngradedPractice] is true) ungraded practice assessments.
  List<SyncedTaskCandidate> filterAndBuildTasks(
    LmsSyncPayload payload, {
    bool includeUngradedPractice = false,
  }) {
    final index = _CourseIndex.fromPayload(payload);
    final results = <SyncedTaskCandidate>[];
    final seenExternalUids = <String>{};
    final seenCmids = <int>{};
    final seenModInstances = <String>{};

    // 1. Include every graded module (itemtype == 'mod', itemnumber == 0, gradeMax > 0)
    //    and manual gradebook item (itemtype == 'manual', gradeMax > 0).
    for (final item in payload.gradeItems) {
      final gradeMax = item.gradeMax ?? 0;
      if (gradeMax <= 0) continue;

      if (item.itemType == 'manual') {
        final uid = 'moodle:${payload.course.courseId}:manual:${item.id}';
        if (!seenExternalUids.add(uid)) continue;

        final isGradedDone = item.gradeRaw != null;
        results.add(
          SyncedTaskCandidate(
            externalUid: uid,
            courseId: payload.course.courseId,
            cmid: item.cmid,
            title: _firstNonEmpty([item.itemName]) ?? 'Manual Grade',
            courseName: payload.course.fullname,
            moduleType: 'manual_grade',
            source: 'API',
            isGraded: true,
            gradeMax: gradeMax,
            gradeRaw: item.gradeRaw,
            lmsStatus: isGradedDone ? 'graded' : 'pending',
            isAutoCompleted: isGradedDone,
          ),
        );
        continue;
      }

      if (item.itemType != 'mod' || item.itemNumber != 0) continue;

      final linkedModule = index.findModule(
        cmid: item.cmid,
        modName: item.itemModule,
        instance: item.itemInstance,
      );
      final rawModName = (item.itemModule ?? linkedModule?.modName ?? '')
          .trim()
          .toLowerCase();
      if (rawModName.isEmpty || materialBlacklist.contains(rawModName)) {
        continue;
      }

      final candidate = _buildModuleCandidate(
        course: payload.course,
        index: index,
        modName: rawModName,
        module: linkedModule,
        gradeItem: item,
        isGraded: true,
      );

      if (seenExternalUids.add(candidate.externalUid)) {
        results.add(candidate);
      }
      if (candidate.cmid != null) {
        seenCmids.add(candidate.cmid!);
      }
      final instanceId = item.itemInstance ?? linkedModule?.instance;
      if (instanceId != null) {
        seenModInstances.add('$rawModName:$instanceId');
      }
    }

    // 2. Optionally include ungraded practice assessments (assign, quiz, vpl, workshop).
    //    Passive materials and ungraded forums are always excluded.
    if (includeUngradedPractice) {
      for (final module in payload.modules) {
        final modName = module.modName.trim().toLowerCase();
        if (modName.isEmpty || materialBlacklist.contains(modName)) continue;
        if (!practiceAssessments.contains(modName)) continue;

        if (seenCmids.contains(module.id)) continue;
        if (module.instance != null &&
            seenModInstances.contains('$modName:${module.instance}')) {
          continue;
        }

        final candidate = _buildModuleCandidate(
          course: payload.course,
          index: index,
          modName: modName,
          module: module,
          gradeItem: null,
          isGraded: false,
        );

        if (seenExternalUids.add(candidate.externalUid)) {
          results.add(candidate);
        }
      }
    }

    return results;
  }

  SyncedTaskCandidate _buildModuleCandidate({
    required LmsCourse course,
    required _CourseIndex index,
    required String modName,
    required LmsCourseModule? module,
    required LmsGradeItem? gradeItem,
    required bool isGraded,
  }) {
    final cmid = module?.id ?? gradeItem?.cmid;
    final instanceId = module?.instance ?? gradeItem?.itemInstance;
    final stableId = instanceId ?? cmid ?? gradeItem?.id ?? 0;
    final externalUid = 'moodle:${course.courseId}:$modName:$stableId';

    final assign = modName == 'assign'
        ? index.findAssign(cmid: cmid, instance: instanceId)
        : null;
    final quiz = modName == 'quiz'
        ? index.findQuiz(cmid: cmid, instance: instanceId)
        : null;
    final completion = cmid != null ? index.completionByCmid[cmid] : null;
    final calendarEvent = index.findCalendarEvent(
      cmid: cmid,
      modName: modName,
      instance: instanceId,
    );

    final deadline = _resolveDeadline(
      assign: assign,
      quiz: quiz,
      module: module,
      calendarEvent: calendarEvent,
    );

    final (lmsStatus, isAutoCompleted) = _resolveStatusAndCompletion(
      module: module,
      gradeItem: gradeItem,
      assign: assign,
      quiz: quiz,
      completion: completion,
    );

    final lockReason = lmsStatus == 'locked'
        ? stripHtml(module?.availabilityInfo)
        : null;
    final description = stripHtml(
      _firstNonEmpty([
        module?.description,
        assign?.intro,
        quiz?.intro,
        calendarEvent?.description,
      ]),
    );
    final title =
        _firstNonEmpty([
          module?.name,
          assign?.name,
          quiz?.name,
          gradeItem?.itemName,
        ]) ??
        'Untitled Activity';
    final activityUrl = _firstNonEmpty([module?.url, calendarEvent?.url]);

    return SyncedTaskCandidate(
      externalUid: externalUid,
      courseId: course.courseId,
      cmid: cmid,
      title: title,
      courseName: course.fullname,
      moduleType: modName,
      description: description,
      activityUrl: activityUrl,
      deadline: deadline,
      source: 'API',
      isGraded: isGraded,
      gradeMax: isGraded ? gradeItem?.gradeMax : null,
      gradeRaw: isGraded ? gradeItem?.gradeRaw : null,
      lmsStatus: lmsStatus,
      lockReason: lockReason,
      isAutoCompleted: isAutoCompleted,
    );
  }

  DateTime? _resolveDeadline({
    required LmsAssignDetail? assign,
    required LmsQuizDetail? quiz,
    required LmsCourseModule? module,
    required LmsCalendarEvent? calendarEvent,
  }) {
    if (assign != null && assign.dueDate > 0) {
      return DateTime.fromMillisecondsSinceEpoch(
        assign.dueDate * 1000,
        isUtc: true,
      );
    }

    if (quiz != null && quiz.timeClose > 0) {
      return DateTime.fromMillisecondsSinceEpoch(
        quiz.timeClose * 1000,
        isUtc: true,
      );
    }

    if (module != null) {
      final fromDates = _resolveDateFromModuleDates(module.dates);
      if (fromDates != null) return fromDates;
    }

    return calendarEvent?.startDateTime;
  }

  DateTime? _resolveDateFromModuleDates(List<LmsModuleDate> dates) {
    for (final entry in dates) {
      if (entry.timestamp <= 0) continue;
      final dataId = entry.dataId?.toLowerCase();
      if (dataId != null && _dueDateIds.contains(dataId)) {
        return entry.dateTime;
      }
    }

    for (final entry in dates) {
      if (entry.timestamp <= 0) continue;
      final label = entry.label.toLowerCase();
      final isOpenLabel =
          label.contains('open') ||
          label.contains('from') ||
          label.contains('start') ||
          label.contains('buka');
      if (isOpenLabel) continue;
      if (label.contains('due') ||
          label.contains('close') ||
          label.contains('batas') ||
          label.contains('tenggat')) {
        return entry.dateTime;
      }
    }

    return null;
  }

  (String, bool) _resolveStatusAndCompletion({
    required LmsCourseModule? module,
    required LmsGradeItem? gradeItem,
    required LmsAssignDetail? assign,
    required LmsQuizDetail? quiz,
    required LmsCompletionState? completion,
  }) {
    if (module != null && !module.userVisible) {
      return ('locked', false);
    }

    if (gradeItem?.gradeRaw != null) {
      return ('graded', true);
    }

    final completionDone =
        (completion?.isCompleted ?? false) ||
        module?.completionDataState == 1 ||
        module?.completionDataState == 2;
    final isSubmitted =
        (assign?.isSubmitted ?? false) ||
        (quiz?.isFinished ?? false) ||
        completionDone;
    if (isSubmitted) {
      return ('submitted', true);
    }

    return ('pending', false);
  }

  /// Strips HTML tags, decodes common entities, and normalizes whitespace.
  /// Returns `null` when [html] is `null` or blank after stripping.
  static String? stripHtml(String? html) {
    if (html == null || html.trim().isEmpty) return null;

    var text = html.replaceAll(_blockBreakPattern, '\n');
    text = text.replaceAll(_htmlTagPattern, '');
    text = _decodeHtmlEntities(text);

    final normalizedLines = text
        .split('\n')
        .map((line) => line.replaceAll(_horizontalSpacesPattern, ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (normalizedLines.isEmpty) return null;
    return normalizedLines.join('\n');
  }

  static String _decodeHtmlEntities(String input) {
    var result = input
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—');

    result = result.replaceAllMapped(_numericEntityPattern, (match) {
      final code = int.tryParse(match.group(1)!);
      return code != null ? String.fromCharCode(code) : match.group(0)!;
    });
    result = result.replaceAllMapped(_hexEntityPattern, (match) {
      final code = int.tryParse(match.group(1)!, radix: 16);
      return code != null ? String.fromCharCode(code) : match.group(0)!;
    });
    return result;
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }
}

class _CourseIndex {
  _CourseIndex({
    required this.modulesByCmid,
    required this.modulesByModInstance,
    required this.assignByCmid,
    required this.assignByInstance,
    required this.quizByCmid,
    required this.quizByInstance,
    required this.completionByCmid,
    required this.calendarEvents,
  });

  factory _CourseIndex.fromPayload(LmsSyncPayload payload) {
    final courseId = payload.course.courseId;

    final modulesByCmid = <int, LmsCourseModule>{};
    final modulesByModInstance = <String, LmsCourseModule>{};
    for (final module in payload.modules) {
      modulesByCmid[module.id] = module;
      if (module.instance != null) {
        final key = '${module.modName.trim().toLowerCase()}:${module.instance}';
        modulesByModInstance[key] = module;
      }
    }

    final assignByCmid = <int, LmsAssignDetail>{};
    final assignByInstance = <int, LmsAssignDetail>{};
    for (final assign in payload.assignments) {
      if (assign.courseId != courseId) continue;
      if (assign.cmid > 0) assignByCmid[assign.cmid] = assign;
      if (assign.id > 0) assignByInstance[assign.id] = assign;
    }

    final quizByCmid = <int, LmsQuizDetail>{};
    final quizByInstance = <int, LmsQuizDetail>{};
    for (final quiz in payload.quizzes) {
      if (quiz.courseId != courseId) continue;
      if (quiz.cmid > 0) quizByCmid[quiz.cmid] = quiz;
      if (quiz.id > 0) quizByInstance[quiz.id] = quiz;
    }

    final completionByCmid = <int, LmsCompletionState>{
      for (final state in payload.completionStates) state.cmid: state,
    };

    final calendarEvents = payload.calendarEvents
        .where((e) => e.courseId == null || e.courseId == courseId)
        .toList();

    return _CourseIndex(
      modulesByCmid: modulesByCmid,
      modulesByModInstance: modulesByModInstance,
      assignByCmid: assignByCmid,
      assignByInstance: assignByInstance,
      quizByCmid: quizByCmid,
      quizByInstance: quizByInstance,
      completionByCmid: completionByCmid,
      calendarEvents: calendarEvents,
    );
  }

  final Map<int, LmsCourseModule> modulesByCmid;
  final Map<String, LmsCourseModule> modulesByModInstance;
  final Map<int, LmsAssignDetail> assignByCmid;
  final Map<int, LmsAssignDetail> assignByInstance;
  final Map<int, LmsQuizDetail> quizByCmid;
  final Map<int, LmsQuizDetail> quizByInstance;
  final Map<int, LmsCompletionState> completionByCmid;
  final List<LmsCalendarEvent> calendarEvents;

  LmsCourseModule? findModule({
    required int? cmid,
    required String? modName,
    required int? instance,
  }) {
    if (cmid != null && modulesByCmid.containsKey(cmid)) {
      return modulesByCmid[cmid];
    }
    if (modName != null && instance != null) {
      return modulesByModInstance['${modName.trim().toLowerCase()}:$instance'];
    }
    return null;
  }

  LmsAssignDetail? findAssign({required int? cmid, required int? instance}) {
    if (cmid != null && assignByCmid.containsKey(cmid)) {
      return assignByCmid[cmid];
    }
    if (instance != null && assignByInstance.containsKey(instance)) {
      return assignByInstance[instance];
    }
    return null;
  }

  LmsQuizDetail? findQuiz({required int? cmid, required int? instance}) {
    if (cmid != null && quizByCmid.containsKey(cmid)) {
      return quizByCmid[cmid];
    }
    if (instance != null && quizByInstance.containsKey(instance)) {
      return quizByInstance[instance];
    }
    return null;
  }

  LmsCalendarEvent? findCalendarEvent({
    required int? cmid,
    required String modName,
    required int? instance,
  }) {
    LmsCalendarEvent? fallback;
    for (final event in calendarEvents) {
      if (event.timeStart <= 0) continue;

      final matchesCmid = cmid != null && event.cmid == cmid;
      final matchesInstance =
          instance != null &&
          event.instance == instance &&
          event.moduleName?.trim().toLowerCase() == modName;
      if (!matchesCmid && !matchesInstance) continue;

      final eventType = event.eventType?.toLowerCase();
      if (eventType != null &&
          TaskFilterEngine._openEventTypes.contains(eventType)) {
        continue;
      }
      if (eventType != null &&
          TaskFilterEngine._preferredDueEventTypes.contains(eventType)) {
        return event;
      }
      fallback ??= event;
    }
    return fallback;
  }
}
