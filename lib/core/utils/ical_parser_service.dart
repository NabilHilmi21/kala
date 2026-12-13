import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Parsed representation of a single `VEVENT` from an RFC 5545 `.ics` feed.
class IcalEvent {
  const IcalEvent({
    required this.uid,
    required this.summary,
    required this.deadline,
    this.description,
    this.categories,
    this.dtStart,
    this.dtEnd,
    this.url,
  });

  final String uid;
  final String summary;
  final String? description;
  final String? categories;
  final tz.TZDateTime? dtStart;
  final tz.TZDateTime? dtEnd;
  final tz.TZDateTime deadline;
  final String? url;

  /// Course name extracted from `CATEGORIES` (used by Moodle calendar exports).
  String? get courseName => categories;
}

/// RFC 5545 iCalendar parser for Moodle `.ics` fallback feeds.
class IcalParserService {
  const IcalParserService();

  static final RegExp _lineBreakPattern = RegExp(r'\r?\n');
  static final RegExp _foldedLinePattern = RegExp(r'\r?\n[ \t]');
  static final RegExp _escapedTextPattern = RegExp(r'\\([nN,;\\])');
  static final RegExp _dateTimePattern = RegExp(
    r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})(Z)?$',
  );
  static final RegExp _dateOnlyPattern = RegExp(r'^(\d{4})(\d{2})(\d{2})$');

  /// Parses [rawIcs] into a list of [IcalEvent] values with timestamps converted
  /// to [targetTimeZone] (defaults to `Asia/Jakarta`).
  ///
  /// Throws a [FormatException] if the input does not contain `BEGIN:VCALENDAR`.
  List<IcalEvent> parse(
    String rawIcs, {
    String targetTimeZone = 'Asia/Jakarta',
  }) {
    _ensureTimeZonesInitialized();
    final targetLocation = tz.getLocation(targetTimeZone);

    final sanitized = rawIcs.startsWith('\uFEFF')
        ? rawIcs.substring(1)
        : rawIcs;
    final unfolded = sanitized.replaceAll(_foldedLinePattern, '');
    final lines = unfolded.split(_lineBreakPattern);

    var hasCalendarHeader = false;
    final componentStack = <String>[];
    _MutableEvent? currentEvent;
    final events = <IcalEvent>[];

    for (final rawLine in lines) {
      if (rawLine.trim().isEmpty) continue;

      final parsedLine = _parseContentLine(rawLine);
      if (parsedLine == null) continue;

      final name = parsedLine.name;
      final value = parsedLine.value;

      if (name == 'BEGIN') {
        final component = value.trim().toUpperCase();
        if (component == 'VCALENDAR') {
          hasCalendarHeader = true;
        }
        componentStack.add(component);

        if (component == 'VEVENT' &&
            componentStack.contains('VCALENDAR') &&
            currentEvent == null) {
          currentEvent = _MutableEvent();
        }
        continue;
      }

      if (name == 'END') {
        final component = value.trim().toUpperCase();
        if (component == 'VEVENT' &&
            componentStack.isNotEmpty &&
            componentStack.last == 'VEVENT' &&
            currentEvent != null) {
          final event = currentEvent.build();
          if (event != null) {
            events.add(event);
          }
          currentEvent = null;
        }
        if (componentStack.isNotEmpty && componentStack.last == component) {
          componentStack.removeLast();
        }
        continue;
      }

      // Only collect properties directly belonging to the active VEVENT
      // (ignore nested components such as VALARM).
      if (currentEvent == null ||
          componentStack.isEmpty ||
          componentStack.last != 'VEVENT') {
        continue;
      }

      switch (name) {
        case 'UID':
          currentEvent.uid = value.trim();
        case 'SUMMARY':
          currentEvent.summary = _unescapeText(value).trim();
        case 'DESCRIPTION':
          final unescaped = _unescapeText(value);
          currentEvent.description = unescaped.trim().isEmpty
              ? null
              : unescaped;
        case 'CATEGORIES':
          final unescaped = _unescapeText(value).trim();
          currentEvent.categories = unescaped.isEmpty ? null : unescaped;
        case 'URL':
          final trimmedUrl = value.trim();
          currentEvent.url = trimmedUrl.isEmpty ? null : trimmedUrl;
        case 'DTSTART':
          currentEvent.dtStart = _parseDateTime(
            value.trim(),
            params: parsedLine.params,
            targetLocation: targetLocation,
          );
        case 'DTEND':
          currentEvent.dtEnd = _parseDateTime(
            value.trim(),
            params: parsedLine.params,
            targetLocation: targetLocation,
          );
      }
    }

    if (!hasCalendarHeader) {
      throw const FormatException(
        'Invalid iCalendar data: missing BEGIN:VCALENDAR.',
      );
    }

    return events;
  }

  static void _ensureTimeZonesInitialized() {
    if (!tz.timeZoneDatabase.isInitialized) {
      tz_data.initializeTimeZones();
    }
  }

  static _ContentLine? _parseContentLine(String line) {
    final colonIndex = _findUnquotedColon(line);
    if (colonIndex <= 0) return null;

    final header = line.substring(0, colonIndex);
    final value = line.substring(colonIndex + 1);
    final headerParts = header.split(';');
    final name = headerParts.first.trim().toUpperCase();
    if (name.isEmpty) return null;

    final params = <String, String>{};
    for (var i = 1; i < headerParts.length; i++) {
      final param = headerParts[i];
      final eqIndex = param.indexOf('=');
      if (eqIndex <= 0) continue;
      final paramKey = param.substring(0, eqIndex).trim().toUpperCase();
      var paramValue = param.substring(eqIndex + 1).trim();
      if (paramValue.length >= 2 &&
          paramValue.startsWith('"') &&
          paramValue.endsWith('"')) {
        paramValue = paramValue.substring(1, paramValue.length - 1);
      }
      params[paramKey] = paramValue;
    }

    return _ContentLine(name: name, params: params, value: value);
  }

  static int _findUnquotedColon(String line) {
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (ch == ':' && !inQuotes) {
        return i;
      }
    }
    return -1;
  }

  static String _unescapeText(String input) {
    return input.replaceAllMapped(_escapedTextPattern, (match) {
      return switch (match.group(1)) {
        'n' || 'N' => '\n',
        ',' => ',',
        ';' => ';',
        r'\' => r'\',
        final other => other ?? '',
      };
    });
  }

  static tz.TZDateTime _parseDateTime(
    String rawValue, {
    required Map<String, String> params,
    required tz.Location targetLocation,
  }) {
    final dateTimeMatch = _dateTimePattern.firstMatch(rawValue);
    if (dateTimeMatch != null) {
      final year = int.parse(dateTimeMatch.group(1)!);
      final month = int.parse(dateTimeMatch.group(2)!);
      final day = int.parse(dateTimeMatch.group(3)!);
      final hour = int.parse(dateTimeMatch.group(4)!);
      final minute = int.parse(dateTimeMatch.group(5)!);
      final second = int.parse(dateTimeMatch.group(6)!);
      final isUtc = dateTimeMatch.group(7) == 'Z';

      if (isUtc) {
        final utc = DateTime.utc(year, month, day, hour, minute, second);
        return tz.TZDateTime.from(utc, targetLocation);
      }

      final tzId = params['TZID'];
      if (tzId != null && tzId.isNotEmpty) {
        final sourceLocation = _tryGetLocation(tzId) ?? targetLocation;
        final sourceDateTime = tz.TZDateTime(
          sourceLocation,
          year,
          month,
          day,
          hour,
          minute,
          second,
        );
        return tz.TZDateTime.from(sourceDateTime, targetLocation);
      }

      // Floating local date-time interpreted in targetTimeZone.
      return tz.TZDateTime(
        targetLocation,
        year,
        month,
        day,
        hour,
        minute,
        second,
      );
    }

    final dateOnlyMatch = _dateOnlyPattern.firstMatch(rawValue);
    if (dateOnlyMatch != null) {
      final year = int.parse(dateOnlyMatch.group(1)!);
      final month = int.parse(dateOnlyMatch.group(2)!);
      final day = int.parse(dateOnlyMatch.group(3)!);
      return tz.TZDateTime(targetLocation, year, month, day, 23, 59);
    }

    throw FormatException('Unsupported iCalendar date-time format: $rawValue');
  }

  static tz.Location? _tryGetLocation(String name) {
    try {
      return tz.getLocation(name);
    } on tz.LocationNotFoundException {
      return null;
    }
  }
}

class _ContentLine {
  const _ContentLine({
    required this.name,
    required this.params,
    required this.value,
  });

  final String name;
  final Map<String, String> params;
  final String value;
}

class _MutableEvent {
  String? uid;
  String? summary;
  String? description;
  String? categories;
  tz.TZDateTime? dtStart;
  tz.TZDateTime? dtEnd;
  String? url;

  IcalEvent? build() {
    final deadline = dtEnd ?? dtStart;
    if (deadline == null) return null;

    final rawSummary = (summary ?? '').trim();
    final effectiveSummary =
        rawSummary.isNotEmpty ? rawSummary : 'Aktivitas Kalender';
    final rawUid = (uid ?? '').trim();
    final effectiveUid = rawUid.isNotEmpty
        ? rawUid
        : 'gen-${sha256.convert(utf8.encode('$effectiveSummary|${deadline.toUtc().toIso8601String()}')).toString().substring(0, 16)}';

    return IcalEvent(
      uid: effectiveUid,
      summary: effectiveSummary,
      description: description,
      categories: categories,
      dtStart: dtStart,
      dtEnd: dtEnd,
      deadline: deadline,
      url: url,
    );
  }
}
