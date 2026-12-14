import 'dart:math';

import 'package:dio/dio.dart';

import '../models/lms_models.dart';
import '../utils/moodle_auth_parser.dart';
import 'lms_data_source.dart';
import 'secure_storage_service.dart';
import 'task_filter_engine.dart';

/// Primary LMS data source talking to Moodle Mobile Web Services (`moodle_mobile_app`).
class MoodleApiService implements LmsDataSource {
  MoodleApiService({
    required this._dio,
    required this._storage,
    this._filterEngine = const TaskFilterEngine(),
  });

  final Dio _dio;
  final SecureStorageService _storage;
  final TaskFilterEngine _filterEngine;

  static const int _maxConcurrentCourses = 3;
  static const int _maxEnrichmentConcurrency = 5;
  static const Duration _requestTimeout = Duration(seconds: 15);

  /// Exchanges a Moodle QR login key (`qrcodetype = 2`) for a `wstoken` bundle.
  Future<MoodleTokenBundle> exchangeQrLoginToken({
    required String siteUrl,
    required String qrLoginKey,
    required int userId,
  }) async {
    final baseUri = _normalizeHttpsBase(siteUrl);
    final endpoint = baseUri.resolve(
      'lib/ajax/service-nologin.php?info=tool_mobile_get_tokens_for_qr_login',
    );

    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        endpoint.toString(),
        data: [
          {
            'index': 0,
            'methodname': 'tool_mobile_get_tokens_for_qr_login',
            'args': {
              'qrloginkey': qrLoginKey,
              'userid': userId,
            },
          },
        ],
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
        ),
      );
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        throw LmsAuthException(
          'Kode QR login ditolak CeLOE (HTTP $statusCode).',
          errorCode: 'http_$statusCode',
        );
      }
      throw LmsSyncException('Koneksi QR login gagal (${e.type.name}).');
    }

    final body = response.data;
    if (body is! List || body.isEmpty || body.first is! Map) {
      throw const LmsSyncException('Respons QR login Moodle tidak valid.');
    }

    final first = Map<String, dynamic>.from(body.first as Map);
    if (first['error'] == true) {
      final exc = first['exception'];
      final msg = exc is Map ? exc['message'] as String? : null;
      throw LmsAuthException(
        msg ?? 'Kode QR login sudah kedaluwarsa atau tidak valid.',
      );
    }

    final data = first['data'];
    if (data is! Map) {
      throw const LmsSyncException('Data token QR login kosong.');
    }

    final token = (data['token'] as String? ?? '').trim();
    final privateToken = (data['privatetoken'] as String?)?.trim();
    if (token.isEmpty) {
      throw const LmsAuthException('Token QR login tidak ditemukan.');
    }

    return MoodleTokenBundle(
      wsToken: token,
      privateToken: privateToken?.isEmpty ?? true ? null : privateToken,
    );
  }

  @override
  Future<LmsFetchResult> fetchCoursesAndTasks({
    required Set<int> hiddenCourseIds,
    required bool includeUngradedPractice,
  }) async {
    final token = (await _storage.getWsToken())?.trim() ?? '';
    if (token.isEmpty) {
      throw const LmsAuthException('Sesi CeLOE belum tersedia. Silakan login.');
    }
    final rawSiteUrl =
        await _storage.getSiteUrl() ?? MoodleAuthParser.defaultCeloeBaseUrl;
    final baseUri = _normalizeHttpsBase(rawSiteUrl);

    final siteInfo = await _callWsMap(
      baseUri: baseUri,
      token: token,
      function: 'core_webservice_get_site_info',
    );
    final userId = _parseInt(siteInfo['userid']);
    if (userId == null || userId <= 0) {
      throw const LmsSyncException('Gagal membaca userid dari CeLOE.');
    }

    final rawCourses = await _callWsList(
      baseUri: baseUri,
      token: token,
      function: 'core_enrol_get_users_courses',
      params: {'userid': userId},
    );

    final courses = rawCourses
        .whereType<Map>()
        .map((m) => LmsCourse.fromJson(Map<String, dynamic>.from(m)))
        .where((c) => c.courseId > 0)
        .toList(growable: false);

    final activeCourses = courses
        .where((c) => !hiddenCourseIds.contains(c.courseId))
        .toList(growable: false);

    if (activeCourses.isEmpty) {
      return LmsFetchResult(courses: courses, tasks: const []);
    }

    final activeCourseIds = activeCourses.map((c) => c.courseId).toList();
    final batchResults = await Future.wait<Object>([
      _fetchAssignmentsBatch(
        baseUri: baseUri,
        token: token,
        courseIds: activeCourseIds,
      ),
      _fetchQuizzesBatch(
        baseUri: baseUri,
        token: token,
        courseIds: activeCourseIds,
      ),
    ]);
    final assignByCourse = batchResults[0] as Map<int, List<LmsAssignDetail>>;
    final quizByCourse = batchResults[1] as Map<int, List<LmsQuizDetail>>;

    final payloads = <LmsSyncPayload>[];
    for (var i = 0; i < activeCourses.length; i += _maxConcurrentCourses) {
      final chunk = activeCourses.sublist(
        i,
        min(i + _maxConcurrentCourses, activeCourses.length),
      );
      final chunkResults = await Future.wait(
        chunk.map(
          (course) => _fetchCoursePayload(
            baseUri: baseUri,
            token: token,
            userId: userId,
            course: course,
            courseAssignments: assignByCourse[course.courseId] ?? const [],
            courseQuizzes: quizByCourse[course.courseId] ?? const [],
          ),
        ),
      );
      payloads.addAll(chunkResults);
    }

    final tasks = _filterEngine.filterAndBuildAll(
      payloads,
      includeUngradedPractice: includeUngradedPractice,
    );

    return LmsFetchResult(courses: courses, tasks: tasks);
  }

  Future<LmsSyncPayload> _fetchCoursePayload({
    required Uri baseUri,
    required String token,
    required int userId,
    required LmsCourse course,
    required List<LmsAssignDetail> courseAssignments,
    required List<LmsQuizDetail> courseQuizzes,
  }) async {
    final results = await Future.wait<Object>([
      _fetchGradeItems(
        baseUri: baseUri,
        token: token,
        courseId: course.courseId,
        userId: userId,
      ),
      _fetchCourseContents(
        baseUri: baseUri,
        token: token,
        courseId: course.courseId,
      ),
      _fetchCompletionStates(
        baseUri: baseUri,
        token: token,
        courseId: course.courseId,
        userId: userId,
      ),
      _fetchCalendarEvents(
        baseUri: baseUri,
        token: token,
        courseId: course.courseId,
      ),
    ]);

    final gradeItems = results[0] as List<LmsGradeItem>;
    final modules = results[1] as List<LmsCourseModule>;
    final completions = results[2] as List<LmsCompletionState>;
    final calendarEvents = results[3] as List<LmsCalendarEvent>;

    final alreadyCompletedCmids = <int>{
      for (final completion in completions)
        if (completion.state == 1 || completion.state == 2) completion.cmid,
    };

    final gradedInstancesByModule = <String, Set<int>>{};
    final alreadyGradedInstancesByModule = <String, Set<int>>{};
    for (final item in gradeItems) {
      if (item.itemType == 'mod' &&
          (item.itemNumber ?? 0) == 0 &&
          (item.gradeMax ?? 0) > 0 &&
          item.itemModule != null &&
          item.itemInstance != null) {
        gradedInstancesByModule
            .putIfAbsent(item.itemModule!, () => <int>{})
            .add(item.itemInstance!);
        if (item.gradeRaw != null) {
          alreadyGradedInstancesByModule
              .putIfAbsent(item.itemModule!, () => <int>{})
              .add(item.itemInstance!);
        }
      }
    }

    final gradedAssignIds = gradedInstancesByModule['assign'] ?? const <int>{};
    final gradedQuizIds = gradedInstancesByModule['quiz'] ?? const <int>{};
    final alreadyGradedAssignIds =
        alreadyGradedInstancesByModule['assign'] ?? const <int>{};
    final alreadyGradedQuizIds =
        alreadyGradedInstancesByModule['quiz'] ?? const <int>{};

    final enrichedAssignments = <LmsAssignDetail>[];
    for (var i = 0; i < courseAssignments.length; i += _maxEnrichmentConcurrency) {
      final chunk = courseAssignments.sublist(
        i,
        min(i + _maxEnrichmentConcurrency, courseAssignments.length),
      );
      enrichedAssignments.addAll(
        await Future.wait(
          chunk.map((assign) async {
            if (!gradedAssignIds.contains(assign.id) ||
                alreadyGradedAssignIds.contains(assign.id) ||
                alreadyCompletedCmids.contains(assign.cmid)) {
              return assign;
            }
            final submitted = await _isAssignSubmitted(
              baseUri: baseUri,
              token: token,
              assignId: assign.id,
              userId: userId,
            );
            return LmsAssignDetail(
              id: assign.id,
              cmid: assign.cmid,
              courseId: assign.courseId,
              name: assign.name,
              intro: assign.intro,
              dueDate: assign.dueDate,
              cutoffDate: assign.cutoffDate,
              grade: assign.grade,
              isSubmitted: submitted,
              submissionStatus: submitted ? 'submitted' : null,
            );
          }),
        ),
      );
    }

    final enrichedQuizzes = <LmsQuizDetail>[];
    for (var i = 0; i < courseQuizzes.length; i += _maxEnrichmentConcurrency) {
      final chunk = courseQuizzes.sublist(
        i,
        min(i + _maxEnrichmentConcurrency, courseQuizzes.length),
      );
      enrichedQuizzes.addAll(
        await Future.wait(
          chunk.map((quiz) async {
            if (!gradedQuizIds.contains(quiz.id) ||
                alreadyGradedQuizIds.contains(quiz.id) ||
                alreadyCompletedCmids.contains(quiz.cmid)) {
              return quiz;
            }
            final finished = await _isQuizFinished(
              baseUri: baseUri,
              token: token,
              quizId: quiz.id,
              userId: userId,
            );
            return LmsQuizDetail(
              id: quiz.id,
              cmid: quiz.cmid,
              courseId: quiz.courseId,
              name: quiz.name,
              intro: quiz.intro,
              timeOpen: quiz.timeOpen,
              timeClose: quiz.timeClose,
              grade: quiz.grade,
              isFinished: finished,
              attemptState: finished ? 'finished' : null,
            );
          }),
        ),
      );
    }

    return LmsSyncPayload(
      course: course,
      gradeItems: gradeItems,
      modules: modules,
      assignments: enrichedAssignments,
      quizzes: enrichedQuizzes,
      completionStates: completions,
      calendarEvents: calendarEvents,
    );
  }

  Future<List<LmsGradeItem>> _fetchGradeItems({
    required Uri baseUri,
    required String token,
    required int courseId,
    required int userId,
  }) async {
    final data = await _callWsMap(
      baseUri: baseUri,
      token: token,
      function: 'gradereport_user_get_grade_items',
      params: {'courseid': courseId, 'userid': userId},
    );
    final userGrades = data['usergrades'];
    if (userGrades is! List || userGrades.isEmpty) return const [];

    final first = userGrades.first;
    if (first is! Map) return const [];
    final items = first['gradeitems'];
    if (items is! List) return const [];

    return items
        .whereType<Map>()
        .map((m) => LmsGradeItem.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  Future<List<LmsCourseModule>> _fetchCourseContents({
    required Uri baseUri,
    required String token,
    required int courseId,
  }) async {
    final sections = await _callWsList(
      baseUri: baseUri,
      token: token,
      function: 'core_course_get_contents',
      params: {'courseid': courseId},
    );

    final modules = <LmsCourseModule>[];
    for (final section in sections) {
      if (section is! Map) continue;
      final rawMods = section['modules'];
      if (rawMods is! List) continue;
      for (final rawMod in rawMods) {
        if (rawMod is Map) {
          modules.add(
            LmsCourseModule.fromJson(Map<String, dynamic>.from(rawMod)),
          );
        }
      }
    }
    return modules;
  }

  Future<List<LmsCompletionState>> _fetchCompletionStates({
    required Uri baseUri,
    required String token,
    required int courseId,
    required int userId,
  }) async {
    try {
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'core_completion_get_activities_completion_status',
        params: {'courseid': courseId, 'userid': userId},
      );
      final statuses = data['statuses'];
      if (statuses is! List) return const [];
      return statuses
          .whereType<Map>()
          .map((m) => LmsCompletionState.fromJson(Map<String, dynamic>.from(m)))
          .toList(growable: false);
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      // Completion tracking may be disabled on a specific course.
      return const [];
    }
  }

  Future<List<LmsCalendarEvent>> _fetchCalendarEvents({
    required Uri baseUri,
    required String token,
    required int courseId,
  }) async {
    try {
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'core_calendar_get_action_events_by_courses',
        params: {'courseids[0]': courseId, 'limitnum': 50},
      );
      final grouped = data['groupedbycourse'];
      if (grouped is! List) return const [];
      final events = <LmsCalendarEvent>[];
      for (final group in grouped) {
        if (group is! Map) continue;
        final rawEvents = group['events'];
        if (rawEvents is! List) continue;
        for (final rawEvent in rawEvents) {
          if (rawEvent is Map) {
            events.add(
              LmsCalendarEvent.fromJson(Map<String, dynamic>.from(rawEvent)),
            );
          }
        }
      }
      return events;
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      return const [];
    }
  }

  Future<Map<int, List<LmsAssignDetail>>> _fetchAssignmentsBatch({
    required Uri baseUri,
    required String token,
    required List<int> courseIds,
  }) async {
    try {
      final params = <String, dynamic>{};
      for (var i = 0; i < courseIds.length; i++) {
        params['courseids[$i]'] = courseIds[i];
      }
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'mod_assign_get_assignments',
        params: params,
      );
      final rawCourses = data['courses'];
      if (rawCourses is! List) return const {};

      final map = <int, List<LmsAssignDetail>>{};
      for (final rawCourse in rawCourses) {
        if (rawCourse is! Map) continue;
        final cid = _parseInt(rawCourse['id']);
        final rawAssigns = rawCourse['assignments'];
        if (cid == null || rawAssigns is! List) continue;
        map[cid] = rawAssigns
            .whereType<Map>()
            .map((m) => LmsAssignDetail.fromJson(Map<String, dynamic>.from(m)))
            .toList(growable: false);
      }
      return map;
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      return const {};
    }
  }

  Future<Map<int, List<LmsQuizDetail>>> _fetchQuizzesBatch({
    required Uri baseUri,
    required String token,
    required List<int> courseIds,
  }) async {
    try {
      final params = <String, dynamic>{};
      for (var i = 0; i < courseIds.length; i++) {
        params['courseids[$i]'] = courseIds[i];
      }
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'mod_quiz_get_quizzes_by_courses',
        params: params,
      );
      final rawQuizzes = data['quizzes'];
      if (rawQuizzes is! List) return const {};

      final map = <int, List<LmsQuizDetail>>{};
      for (final rawQuiz in rawQuizzes) {
        if (rawQuiz is! Map) continue;
        final detail =
            LmsQuizDetail.fromJson(Map<String, dynamic>.from(rawQuiz));
        if (detail.courseId <= 0) continue;
        map.putIfAbsent(detail.courseId, () => <LmsQuizDetail>[]).add(detail);
      }
      return map;
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      return const {};
    }
  }

  Future<bool> _isAssignSubmitted({
    required Uri baseUri,
    required String token,
    required int assignId,
    required int userId,
  }) async {
    try {
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'mod_assign_get_submission_status',
        params: {'assignid': assignId, 'userid': userId},
      );
      final lastAttempt = data['lastattempt'];
      if (lastAttempt is! Map) return false;
      final submission = lastAttempt['submission'];
      if (submission is! Map) return false;
      return (submission['status'] as String?) == 'submitted';
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isQuizFinished({
    required Uri baseUri,
    required String token,
    required int quizId,
    required int userId,
  }) async {
    try {
      final data = await _callWsMap(
        baseUri: baseUri,
        token: token,
        function: 'mod_quiz_get_user_attempts',
        params: {'quizid': quizId, 'userid': userId, 'status': 'finished'},
      );
      final attempts = data['attempts'];
      return attempts is List && attempts.isNotEmpty;
    } on LmsAuthException {
      rethrow;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> _callWsMap({
    required Uri baseUri,
    required String token,
    required String function,
    Map<String, dynamic> params = const {},
  }) async {
    final decoded = await _callWsRaw(
      baseUri: baseUri,
      token: token,
      function: function,
      params: params,
    );
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw LmsSyncException('Respons $function bukan objek JSON.');
  }

  Future<List<dynamic>> _callWsList({
    required Uri baseUri,
    required String token,
    required String function,
    Map<String, dynamic> params = const {},
  }) async {
    final decoded = await _callWsRaw(
      baseUri: baseUri,
      token: token,
      function: function,
      params: params,
    );
    if (decoded is List) {
      return decoded;
    }
    throw LmsSyncException('Respons $function bukan daftar JSON.');
  }

  Future<Object?> _callWsRaw({
    required Uri baseUri,
    required String token,
    required String function,
    Map<String, dynamic> params = const {},
  }) async {
    final endpoint = baseUri.resolve('webservice/rest/server.php');
    final formBody = <String, dynamic>{
      'wstoken': token,
      'wsfunction': function,
      'moodlewsrestformat': 'json',
      ...params,
    };

    try {
      final response = await _dio.post<Object?>(
        endpoint.toString(),
        data: formBody,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          sendTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
        ),
      );
      final data = response.data;
      if (data is Map && data.containsKey('exception')) {
        final errorCode = (data['errorcode'] as String? ?? '').trim();
        final message = (data['message'] as String? ??
                'Permintaan ke CeLOE ditolak ($errorCode).')
            .trim();
        if (errorCode == 'invalidtoken' ||
            errorCode == 'accessexception' ||
            errorCode == 'forcepasswordchangenotice') {
          throw LmsAuthException(message, errorCode: errorCode);
        }
        throw LmsSyncException(message);
      }
      return data;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        throw LmsAuthException(
          'Token CeLOE tidak berlaku (HTTP $statusCode).',
          errorCode: 'http_$statusCode',
        );
      }
      throw LmsSyncException(
        'Koneksi ke CeLOE gagal (${e.type.name}).',
      );
    }
  }

  static Uri _normalizeHttpsBase(String rawUrl) {
    final parsed = Uri.tryParse(rawUrl.trim());
    if (parsed == null || parsed.scheme.toLowerCase() != 'https') {
      throw const LmsSyncException('URL server CeLOE wajib menggunakan HTTPS.');
    }
    final normalizedPath =
        parsed.path.endsWith('/') ? parsed.path : '${parsed.path}/';
    return parsed.replace(path: normalizedPath, query: null, fragment: null);
  }

  static int? _parseInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
