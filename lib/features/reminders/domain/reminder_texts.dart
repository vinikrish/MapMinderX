// Text shown in reminder notifications.

String _shorten(String text, int max) {
  final clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (clean.length <= max) return clean;
  return '${clean.substring(0, max - 1).trimRight()}…';
}

/// Body of a "you are near a saved place" notification.
String locationReminderBody(String notes) {
  final shortNotes = _shorten(notes, 120);
  if (shortNotes.isEmpty) return "You're near this saved place.";
  return "You're near this saved place. $shortNotes";
}

/// Body of a scheduled time-reminder notification.
String timeReminderBody(String notes) {
  final shortNotes = _shorten(notes, 120);
  if (shortNotes.isEmpty) return 'Reminder for this saved place.';
  return shortNotes;
}
