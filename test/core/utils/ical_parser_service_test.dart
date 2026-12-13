import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/utils/ical_parser_service.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  const parser = IcalParserService();

  test(
    'converts UTC DTEND:20261215T165900Z to 2026-12-15 23:59:00 Asia/Jakarta (WIB)',
    () {
      const ics = '''
BEGIN:VCALENDAR\r
VERSION:2.0\r
PRODID:-//Moodle//CeLOE//EN\r
BEGIN:VEVENT\r
UID:98765@celoe.telkomuniversity.ac.id\r
SUMMARY:Tugas Besar Pemrograman Web\r
CATEGORIES:Pemrograman Web\r
DTSTART:20261215T160000Z\r
DTEND:20261215T165900Z\r
URL;VALUE=URI:https://lms.telkomuniversity.ac.id/mod/assign/view.php?id=98765\r
END:VEVENT\r
END:VCALENDAR\r
''';

      final events = parser.parse(ics);
      expect(events, hasLength(1));

      final event = events.single;
      expect(event.uid, '98765@celoe.telkomuniversity.ac.id');
      expect(event.summary, 'Tugas Besar Pemrograman Web');
      expect(event.categories, 'Pemrograman Web');
      expect(event.courseName, 'Pemrograman Web');
      expect(
        event.url,
        'https://lms.telkomuniversity.ac.id/mod/assign/view.php?id=98765',
      );

      expect(event.deadline.year, 2026);
      expect(event.deadline.month, 12);
      expect(event.deadline.day, 15);
      expect(event.deadline.hour, 23);
      expect(event.deadline.minute, 59);
      expect(event.deadline.second, 0);
      expect(event.deadline.location.name, 'Asia/Jakarta');
      expect(event.deadline.timeZoneOffset, const Duration(hours: 7));
      expect(event.deadline.timeZoneName, 'WIB');
    },
  );

  test(
    'unfolds RFC 5545 folded SUMMARY and DESCRIPTION lines and unescapes characters',
    () {
      const ics =
          'BEGIN:VCALENDAR\r\n'
          'VERSION:2.0\r\n'
          'BEGIN:VEVENT\r\n'
          'UID:fold-1@celoe\r\n'
          'SUMMARY:Kuis 2 Algoritma \r\n'
          ' dan Struktur\r\n'
          '\tData\n'
          '  (Kelas IF-47)\r\n'
          'DESCRIPTION:Kumpulkan file PDF\\, ZIP\\; dan laporan.\\n\n'
          '\tPath contoh: C:\\\\tugas\\\\laporan.pdf\\n\r\n'
          ' Jangan terlambat!\r\n'
          'CATEGORIES:Algoritma\\, Struktur Data\r\n'
          'DTEND:20261215T165900Z\r\n'
          'END:VEVENT\r\n'
          'END:VCALENDAR';

      final events = parser.parse(ics);
      expect(events, hasLength(1));

      final event = events.single;
      expect(event.summary, 'Kuis 2 Algoritma dan StrukturData (Kelas IF-47)');
      expect(
        event.description,
        'Kumpulkan file PDF, ZIP; dan laporan.\n'
        'Path contoh: C:\\tugas\\laporan.pdf\n'
        'Jangan terlambat!',
      );
      expect(event.categories, 'Algoritma, Struktur Data');
    },
  );

  test('throws FormatException when BEGIN:VCALENDAR is missing', () {
    const missingHeader = '''
BEGIN:VEVENT
UID:123
SUMMARY:Invalid Feed
DTEND:20261215T165900Z
END:VEVENT
''';

    expect(() => parser.parse(missingHeader), throwsFormatException);
    expect(() => parser.parse(''), throwsFormatException);
    expect(() => parser.parse('<html>404 Not Found</html>'), throwsFormatException);
  });

  test('supports floating datetime, all-day date, and DTSTART fallback', () {
    tz_data.initializeTimeZones();
    final jakarta = tz.getLocation('Asia/Jakarta');

    const ics = '''
BEGIN:VCALENDAR
BEGIN:VEVENT
UID:floating-1
SUMMARY:Floating Deadline
DTEND:20261220T213000
END:VEVENT
BEGIN:VEVENT
UID:allday-1
SUMMARY:All Day Deadline
DTSTART;VALUE=DATE:20261225
END:VEVENT
BEGIN:VEVENT
UID:fallback-1
SUMMARY:Start Only With Alarm
DTSTART:20261230T100000Z
BEGIN:VALARM
ACTION:DISPLAY
DESCRIPTION:Alarm description should not overwrite VEVENT
SUMMARY:Alarm summary should not overwrite VEVENT
END:VALARM
END:VEVENT
END:VCALENDAR
''';

    final events = parser.parse(ics);
    expect(events, hasLength(3));

    expect(events[0].deadline, tz.TZDateTime(jakarta, 2026, 12, 20, 21, 30, 0));

    expect(events[1].dtEnd, isNull);
    expect(events[1].dtStart, tz.TZDateTime(jakarta, 2026, 12, 25, 23, 59, 0));
    expect(events[1].deadline, tz.TZDateTime(jakarta, 2026, 12, 25, 23, 59, 0));

    expect(events[2].summary, 'Start Only With Alarm');
    expect(events[2].description, isNull);
    expect(events[2].deadline, tz.TZDateTime(jakarta, 2026, 12, 30, 17, 0, 0));
  });

  test('handles quoted colons in parameters and missing UID/SUMMARY fallbacks',
      () {
    const ics = '''BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
DTEND;TZID="Asia/Jakarta":20261220T213000
DESCRIPTION;ALTREP="https://lms.telkomuniversity.ac.id/mod/assign/view.php?id=1":Cek portal
END:VEVENT
END:VCALENDAR''';

    final events = parser.parse(ics);
    expect(events, hasLength(1));
    expect(events.first.uid, startsWith('gen-'));
    expect(events.first.summary, 'Aktivitas Kalender');
    expect(events.first.description, 'Cek portal');
  });
}
