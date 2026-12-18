import 'dart:convert';

import '../data/models/training.dart';

/// Builds an iCalendar (.ics) file for one or more training sessions, for
/// "Προσθήκη στο ημερολόγιο". Times are written in UTC, so calendars show
/// them in the user's own time zone.
String buildTrainingIcs(
  List<TrainingSession> sessions, {
  String teamName = 'Σωματείο',
  DateTime? now,
}) {
  final stamp = _utc(now ?? DateTime.now());
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Amatero//Club App//EL',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'X-WR-CALNAME:${_escape('$teamName · Προπονήσεις')}',
  ];
  for (final s in sessions) {
    final description = [
      if (s.focus.isNotEmpty) s.focus,
      if ((s.coachNote ?? '').isNotEmpty) s.coachNote!,
      if ((s.bringNotes ?? '').isNotEmpty) 'Τι να φέρω: ${s.bringNotes}',
    ].join('\n');
    lines.addAll([
      'BEGIN:VEVENT',
      'UID:${s.id}@amatero-club',
      'DTSTAMP:$stamp',
      'DTSTART:${_utc(s.start)}',
      'DTEND:${_utc(s.end)}',
      'SUMMARY:${_escape('Προπόνηση · $teamName')}',
      'LOCATION:${_escape(s.place)}',
      if (description.isNotEmpty) 'DESCRIPTION:${_escape(description)}',
      'STATUS:${s.cancelled ? 'CANCELLED' : 'CONFIRMED'}',
      'END:VEVENT',
    ]);
  }
  lines.add('END:VCALENDAR');
  return '${lines.map(_fold).join('\r\n')}\r\n';
}

/// 20261130T173000Z
String _utc(DateTime d) {
  final u = d.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${u.year.toString().padLeft(4, '0')}${two(u.month)}${two(u.day)}'
      'T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
}

/// RFC 5545 text escaping.
String _escape(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', r'\n')
    .replaceAll('\n', r'\n');

/// Lines longer than 75 bytes continue on the next line, starting with a
/// space (multi-byte Greek characters are never split).
String _fold(String line) {
  final out = StringBuffer();
  var bytes = 0;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (bytes + size > 75) {
      out.write('\r\n ');
      bytes = 1;
    }
    out.write(char);
    bytes += size;
  }
  return out.toString();
}
