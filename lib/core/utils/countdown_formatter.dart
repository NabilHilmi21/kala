import 'package:intl/intl.dart';

/// Urgency buckets displayed on the Kala dashboard.
enum UrgencyBucket {
  critical,
  upcoming,
  later,
  noDueDate,
  overdue,
}

/// Classifies tasks and formats countdown strings in Indonesian.
class CountdownFormatter {
  const CountdownFormatter._();

  static UrgencyBucket classify(DateTime? effectiveDeadline, DateTime now) {
    if (effectiveDeadline == null) return UrgencyBucket.noDueDate;
    final diff = effectiveDeadline.toUtc().difference(now.toUtc());
    if (diff.isNegative) return UrgencyBucket.overdue;
    if (diff < const Duration(hours: 24)) return UrgencyBucket.critical;
    if (diff <= const Duration(days: 3)) return UrgencyBucket.upcoming;
    return UrgencyBucket.later;
  }

  static String formatRemaining(DateTime? effectiveDeadline, DateTime now) {
    if (effectiveDeadline == null) return 'Tanpa tenggat';
    final diff = effectiveDeadline.toUtc().difference(now.toUtc());
    if (diff.isNegative) {
      return 'Terlewat ${_formatDuration(diff.abs())}';
    }
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds} dtk lagi';
    }
    return '${_formatDuration(diff)} lagi';
  }

  static String formatWibDateTime(DateTime utcOrLocal) {
    final wib = utcOrLocal.toUtc().add(const Duration(hours: 7));
    return '${DateFormat('dd MMM yyyy, HH:mm').format(wib)} WIB';
  }

  static String _formatDuration(Duration duration) {
    if (duration.inDays >= 1) {
      final days = duration.inDays;
      final hours = duration.inHours % 24;
      if (hours == 0) return '$days hari';
      return '$days hari $hours jam';
    }
    if (duration.inHours >= 1) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      if (minutes == 0) return '$hours jam';
      return '$hours jam $minutes mnt';
    }
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes < 10) {
      return '$minutes mnt ${seconds.toString().padLeft(2, '0')} dtk';
    }
    return '$minutes mnt';
  }
}
