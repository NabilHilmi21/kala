/// Application-wide constants and display labels for Kala.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Kala';
  static const List<int> syncIntervalOptions = [1, 3, 6, 12];

  static String moduleTypeLabel(String moduleType) {
    switch (moduleType) {
      case 'assign':
        return 'Tugas';
      case 'quiz':
        return 'Kuis';
      case 'vpl':
        return 'VPL';
      case 'h5p':
      case 'h5pactivity':
      case 'hvp':
        return 'H5P';
      case 'forum':
        return 'Forum Bernilai';
      case 'workshop':
        return 'Workshop';
      case 'lesson':
        return 'Lesson';
      case 'lti':
        return 'External Tool';
      case 'scorm':
        return 'SCORM';
      case 'manual_grade':
        return 'Nilai Manual';
      case 'ical':
        return 'Kalender';
      case 'custom':
        return 'Manual';
      default:
        return moduleType.toUpperCase();
    }
  }

  static String lmsStatusLabel(String? lmsStatus) {
    switch (lmsStatus) {
      case 'submitted':
        return 'Sudah dikumpulkan';
      case 'graded':
        return 'Sudah dinilai';
      case 'locked':
        return 'Terkunci prasyarat';
      case 'pending':
      default:
        return 'Belum dikerjakan';
    }
  }
}
