import '../models/lms_models.dart';

/// Thrown when Moodle credentials/tokens are rejected or expired, or iCal feed returns 401/403/404.
class LmsAuthException implements Exception {
  const LmsAuthException(this.message, {this.errorCode});

  final String message;
  final String? errorCode;

  @override
  String toString() => 'LmsAuthException($errorCode): $message';
}

/// Thrown on network or unexpected format failures during LMS sync.
class LmsSyncException implements Exception {
  const LmsSyncException(this.message);

  final String message;

  @override
  String toString() => 'LmsSyncException: $message';
}

/// Combined fetch result returned by an [LmsDataSource].
class LmsFetchResult {
  const LmsFetchResult({
    required this.courses,
    required this.tasks,
  });

  final List<LmsCourse> courses;
  final List<SyncedTaskCandidate> tasks;
}

/// Abstract LMS data source supporting Moodle REST API (primary) and iCal feed (fallback).
abstract class LmsDataSource {
  Future<LmsFetchResult> fetchCoursesAndTasks({
    required Set<int> hiddenCourseIds,
    required bool includeUngradedPractice,
  });
}
