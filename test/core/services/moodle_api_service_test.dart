import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/services/ical_data_source.dart';
import 'package:kala/core/services/lms_data_source.dart';
import 'package:kala/core/services/moodle_api_service.dart';
import 'package:kala/core/services/secure_storage_service.dart';
import 'package:mocktail/mocktail.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

typedef _StubHandler = ResponseBody Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._handler);

  final _StubHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late MockSecureStorageService storage;

  setUp(() {
    storage = MockSecureStorageService();
    when(() => storage.getWsToken()).thenAnswer((_) async => 'secret-token');
    when(() => storage.getSiteUrl())
        .thenAnswer((_) async => 'https://lms.telkomuniversity.ac.id');
    when(() => storage.getIcalUrl()).thenAnswer(
      (_) async =>
          'https://lms.telkomuniversity.ac.id/calendar/export_execute.php?userid=1&authtoken=abc',
    );
  });

  test('throws LmsAuthException when Moodle returns invalidtoken', () async {
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
      return _jsonBody({
        'exception': 'moodle_exception',
        'errorcode': 'invalidtoken',
        'message': 'Invalid token - token not found',
      });
    });

    final service = MoodleApiService(dio: dio, storage: storage);

    expect(
      () => service.fetchCoursesAndTasks(
        hiddenCourseIds: const {},
        includeUngradedPractice: false,
      ),
      throwsA(isA<LmsAuthException>()),
    );
  });

  test('aggregates active courses, filters materials, and skips hidden courses',
      () async {
    final calledCourseIdsForContents = <int>[];
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
      final data = options.data;
      if (data is Map) {
        final fn = data['wsfunction'];
        if (fn == 'core_webservice_get_site_info') {
          return _jsonBody({'userid': 42});
        }
        if (fn == 'core_enrol_get_users_courses') {
          return _jsonBody([
            {
              'id': 10,
              'fullname': 'Struktur Data',
              'shortname': 'STD-01',
              'enddate': 0,
            },
            {
              'id': 20,
              'fullname': 'Matkul Lama',
              'shortname': 'OLD-01',
              'enddate': 0,
            },
          ]);
        }
        if (fn == 'mod_assign_get_assignments') {
          return _jsonBody({
            'courses': [
              {
                'id': 10,
                'assignments': [
                  {
                    'id': 501,
                    'cmid': 801,
                    'course': 10,
                    'name': 'Tugas Graph',
                    'duedate': 1797353940,
                    'grade': 100,
                  },
                ],
              },
            ],
          });
        }
        if (fn == 'mod_quiz_get_quizzes_by_courses') {
          return _jsonBody({'quizzes': []});
        }
        if (fn == 'gradereport_user_get_grade_items') {
          return _jsonBody({
            'usergrades': [
              {
                'courseid': 10,
                'gradeitems': [
                  {
                    'id': 1,
                    'itemname': 'Tugas Graph',
                    'itemtype': 'mod',
                    'itemmodule': 'assign',
                    'iteminstance': 501,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': null,
                  },
                  {
                    'id': 2,
                    'itemname': 'VPL Tanpa Tenggat',
                    'itemtype': 'mod',
                    'itemmodule': 'vpl',
                    'iteminstance': 601,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': null,
                  },
                ],
              },
            ],
          });
        }
        if (fn == 'core_course_get_contents') {
          final cid = data['courseid'] as int;
          calledCourseIdsForContents.add(cid);
          return _jsonBody([
            {
              'id': 1,
              'name': 'Pertemuan 1',
              'modules': [
                {
                  'id': 999,
                  'modname': 'resource',
                  'instance': 99,
                  'name': 'Slide Materi.pdf',
                  'uservisible': true,
                },
                {
                  'id': 801,
                  'modname': 'assign',
                  'instance': 501,
                  'name': 'Tugas Graph',
                  'url':
                      'https://lms.telkomuniversity.ac.id/mod/assign/view.php?id=801',
                  'uservisible': true,
                },
                {
                  'id': 802,
                  'modname': 'vpl',
                  'instance': 601,
                  'name': 'VPL Tanpa Tenggat',
                  'url':
                      'https://lms.telkomuniversity.ac.id/mod/vpl/view.php?id=802',
                  'uservisible': true,
                },
              ],
            },
          ]);
        }
        if (fn == 'core_completion_get_activities_completion_status') {
          return _jsonBody({'statuses': []});
        }
        if (fn == 'core_calendar_get_action_events_by_courses') {
          return _jsonBody({'groupedbycourse': []});
        }
        if (fn == 'mod_assign_get_submission_status') {
          return _jsonBody({
            'lastattempt': {
              'submission': {'status': 'new'},
            },
          });
        }
      }
      return _jsonBody({});
    });

    final service = MoodleApiService(dio: dio, storage: storage);
    final result = await service.fetchCoursesAndTasks(
      hiddenCourseIds: {20},
      includeUngradedPractice: false,
    );

    expect(result.courses, hasLength(2));
    expect(calledCourseIdsForContents, [10]);
    expect(result.tasks, hasLength(2));
    expect(result.tasks.any((t) => t.moduleType == 'resource'), isFalse);
    expect(result.tasks.map((t) => t.title),
        containsAll(['Tugas Graph', 'VPL Tanpa Tenggat']));
  });

  test('IcalDataSource throws LmsAuthException on HTTP 403 and parses valid feed',
      () async {
    final failDio = Dio();
    failDio.httpClientAdapter = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString('Forbidden', 403),
    );
    final failingIcal = IcalDataSource(dio: failDio, storage: storage);

    await expectLater(
      () => failingIcal.fetchCoursesAndTasks(
        hiddenCourseIds: const {},
        includeUngradedPractice: false,
      ),
      throwsA(isA<LmsAuthException>()),
    );

    const sampleIcs = '''BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
UID:123@lms.telkomuniversity.ac.id
SUMMARY:Kuis 1
CATEGORIES:Kalkulus
DTEND:20261215T165900Z
END:VEVENT
END:VCALENDAR''';
    final okDio = Dio();
    okDio.httpClientAdapter = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString(sampleIcs, 200),
    );
    final okIcal = IcalDataSource(dio: okDio, storage: storage);
    final result = await okIcal.fetchCoursesAndTasks(
      hiddenCourseIds: const {},
      includeUngradedPractice: false,
    );

    expect(result.tasks, hasLength(1));
    expect(result.tasks.first.source, 'ICAL');
    expect(result.tasks.first.externalUid, 'ical:123@lms.telkomuniversity.ac.id');
  });

  test('skips submission/attempt HTTP calls for already-graded or completed items',
      () async {
    final checkedAssignIds = <int>[];
    final checkedQuizIds = <int>[];
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
      final data = options.data;
      if (data is Map) {
        final fn = data['wsfunction'];
        if (fn == 'core_webservice_get_site_info') {
          return _jsonBody({'userid': 42});
        }
        if (fn == 'core_enrol_get_users_courses') {
          return _jsonBody([
            {
              'id': 10,
              'fullname': 'Basis Data',
              'shortname': 'BD-01',
              'enddate': 0,
            },
          ]);
        }
        if (fn == 'mod_assign_get_assignments') {
          return _jsonBody({
            'courses': [
              {
                'id': 10,
                'assignments': [
                  {
                    'id': 501,
                    'cmid': 801,
                    'course': 10,
                    'name': 'Tugas Sudah Dinilai',
                    'duedate': 1797353940,
                    'grade': 100,
                  },
                  {
                    'id': 502,
                    'cmid': 802,
                    'course': 10,
                    'name': 'Tugas Belum Dinilai',
                    'duedate': 1797353940,
                    'grade': 100,
                  },
                ],
              },
            ],
          });
        }
        if (fn == 'mod_quiz_get_quizzes_by_courses') {
          return _jsonBody({
            'quizzes': [
              {
                'id': 601,
                'coursemodule': 901,
                'course': 10,
                'name': 'Kuis Sudah Dinilai',
                'timeclose': 1797353940,
                'grade': 100,
              },
              {
                'id': 602,
                'coursemodule': 902,
                'course': 10,
                'name': 'Kuis Selesai Completion',
                'timeclose': 1797353940,
                'grade': 100,
              },
              {
                'id': 603,
                'coursemodule': 903,
                'course': 10,
                'name': 'Kuis Pending',
                'timeclose': 1797353940,
                'grade': 100,
              },
            ],
          });
        }
        if (fn == 'gradereport_user_get_grade_items') {
          return _jsonBody({
            'usergrades': [
              {
                'courseid': 10,
                'gradeitems': [
                  {
                    'id': 1,
                    'itemname': 'Tugas Sudah Dinilai',
                    'itemtype': 'mod',
                    'itemmodule': 'assign',
                    'iteminstance': 501,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': 90.0,
                  },
                  {
                    'id': 2,
                    'itemname': 'Tugas Belum Dinilai',
                    'itemtype': 'mod',
                    'itemmodule': 'assign',
                    'iteminstance': 502,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': null,
                  },
                  {
                    'id': 3,
                    'itemname': 'Kuis Sudah Dinilai',
                    'itemtype': 'mod',
                    'itemmodule': 'quiz',
                    'iteminstance': 601,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': 85.0,
                  },
                  {
                    'id': 4,
                    'itemname': 'Kuis Selesai Completion',
                    'itemtype': 'mod',
                    'itemmodule': 'quiz',
                    'iteminstance': 602,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': null,
                  },
                  {
                    'id': 5,
                    'itemname': 'Kuis Pending',
                    'itemtype': 'mod',
                    'itemmodule': 'quiz',
                    'iteminstance': 603,
                    'itemnumber': 0,
                    'grademax': 100.0,
                    'graderaw': null,
                  },
                ],
              },
            ],
          });
        }
        if (fn == 'core_course_get_contents') {
          return _jsonBody([
            {
              'id': 1,
              'name': 'Pertemuan 1',
              'modules': [
                {
                  'id': 801,
                  'modname': 'assign',
                  'instance': 501,
                  'name': 'Tugas Sudah Dinilai',
                  'uservisible': true,
                },
                {
                  'id': 802,
                  'modname': 'assign',
                  'instance': 502,
                  'name': 'Tugas Belum Dinilai',
                  'uservisible': true,
                },
                {
                  'id': 901,
                  'modname': 'quiz',
                  'instance': 601,
                  'name': 'Kuis Sudah Dinilai',
                  'uservisible': true,
                },
                {
                  'id': 902,
                  'modname': 'quiz',
                  'instance': 602,
                  'name': 'Kuis Selesai Completion',
                  'uservisible': true,
                },
                {
                  'id': 903,
                  'modname': 'quiz',
                  'instance': 603,
                  'name': 'Kuis Pending',
                  'uservisible': true,
                },
              ],
            },
          ]);
        }
        if (fn == 'core_completion_get_activities_completion_status') {
          return _jsonBody({
            'statuses': [
              {'cmid': 902, 'state': 1},
            ],
          });
        }
        if (fn == 'core_calendar_get_action_events_by_courses') {
          return _jsonBody({'groupedbycourse': []});
        }
        if (fn == 'mod_assign_get_submission_status') {
          checkedAssignIds.add(data['assignid'] as int);
          return _jsonBody({
            'lastattempt': {
              'submission': {'status': 'new'},
            },
          });
        }
        if (fn == 'mod_quiz_get_user_attempts') {
          checkedQuizIds.add(data['quizid'] as int);
          return _jsonBody({'attempts': []});
        }
      }
      return _jsonBody({});
    });

    final service = MoodleApiService(dio: dio, storage: storage);
    final result = await service.fetchCoursesAndTasks(
      hiddenCourseIds: const {},
      includeUngradedPractice: false,
    );

    expect(checkedAssignIds, [502]);
    expect(checkedQuizIds, [603]);
    expect(result.tasks, hasLength(5));
  });
}
