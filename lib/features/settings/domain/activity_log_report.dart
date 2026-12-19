/// Plain-text activity log for sending by email (Settings > Activity log >
/// Export). Times are local, with seconds, so they can be matched with
/// system logs.
library;

class LogLine {
  const LogLine(this.at, this.kind, this.message);
  final DateTime at;
  final String kind;
  final String message;
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatLogTime(DateTime t) {
  final l = t.toLocal();
  return '${l.year}-${_two(l.month)}-${_two(l.day)} '
      '${_two(l.hour)}:${_two(l.minute)}:${_two(l.second)}';
}

/// Oldest entry first. [details] are "label: value" lines for the header.
String buildActivityLogReport({
  required List<LogLine> entries,
  required Map<String, String> details,
  required DateTime now,
}) {
  final b = StringBuffer()
    ..writeln('Map Minder activity log')
    ..writeln('Exported: ${formatLogTime(now)} '
        '(UTC${now.timeZoneOffset.isNegative ? '-' : '+'}'
        '${_two(now.timeZoneOffset.inHours.abs())}:'
        '${_two(now.timeZoneOffset.inMinutes.abs() % 60)})');
  for (final e in details.entries) {
    b.writeln('${e.key}: ${e.value}');
  }
  b
    ..writeln()
    ..writeln('${entries.length} entries (oldest first):');
  final sorted = [...entries]..sort((a, c) => a.at.compareTo(c.at));
  for (final e in sorted) {
    b.writeln('${formatLogTime(e.at)}  [${e.kind}]  ${e.message}');
  }
  return b.toString();
}
