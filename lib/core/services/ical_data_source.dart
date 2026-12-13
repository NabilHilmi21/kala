import 'package:dio/dio.dart';

import '../models/lms_models.dart';
import '../utils/ical_parser_service.dart';
import 'lms_data_source.dart';
import 'secure_storage_service.dart';

/// Fallback LMS data source reading Moodle's exported `.ics` calendar feed.
class IcalDataSource implements LmsDataSource {
  IcalDataSource({
    required this._dio,
    required this._storage,
    this._parser = const IcalParserService(),
  });

  final Dio _dio;
  final SecureStorageService _storage;
  final IcalParserService _parser;

  static const Duration _requestTimeout = Duration(seconds: 15);

  /// Validates an `.ics` calendar URL before saving it in onboarding/settings.
  Future<void> validateFeedUrl(String rawUrl) async {
    await _downloadAndParse(rawUrl);
  }

  @override
  Future<LmsFetchResult> fetchCoursesAndTasks({
    required Set<int> hiddenCourseIds,
    required bool includeUngradedPractice,
  }) async {
    final url = (await _storage.getIcalUrl())?.trim() ?? '';
    if (url.isEmpty) {
      throw const LmsAuthException('URL kalender iCal belum diatur.');
    }

    final events = await _downloadAndParse(url);
    final tasks = events.map((event) {
      return SyncedTaskCandidate(
        externalUid: 'ical:${event.uid}',
        courseId: null,
        title: event.summary,
        courseName: (event.courseName?.trim().isNotEmpty ?? false)
            ? event.courseName!.trim()
            : 'Kalender CeLOE',
        moduleType: 'ical',
        description: event.description,
        activityUrl: event.url,
        deadline: event.deadline.toUtc(),
        source: 'ICAL',
        isGraded: true,
        lmsStatus: 'pending',
        isAutoCompleted: false,
      );
    }).toList(growable: false);

    return LmsFetchResult(courses: const [], tasks: tasks);
  }

  Future<List<IcalEvent>> _downloadAndParse(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        (uri.scheme.toLowerCase() != 'https' &&
            uri.scheme.toLowerCase() != 'http')) {
      throw const LmsSyncException('Format URL kalender iCal tidak valid.');
    }

    try {
      final response = await _dio.get<String>(
        uri.toString(),
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
        ),
      );
      final body = response.data ?? '';
      if (!body.trimLeft().startsWith('BEGIN:VCALENDAR')) {
        throw const LmsSyncException(
          'Respons bukan file kalender iCal yang valid (tidak diawali BEGIN:VCALENDAR).',
        );
      }
      return _parser.parse(body);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403 || code == 404) {
        throw LmsAuthException(
          'URL iCal tidak valid atau token dicabut (HTTP $code).',
          errorCode: 'http_$code',
        );
      }
      throw LmsSyncException('Gagal mengunduh feed iCal (${e.type.name}).');
    } on FormatException catch (e) {
      throw LmsSyncException(e.message);
    }
  }
}
