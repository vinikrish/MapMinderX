/// How often a time reminder repeats (Google Calendar style).
enum RepeatUnit { none, day, week, month, year }

/// When a repeating reminder stops.
enum RepeatEnd { never, onDate, afterCount }

const List<String> _weekdayShort = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Repeat rule for a time reminder. Immutable.
///
/// [weekdays] uses [DateTime.monday] (1) .. [DateTime.sunday] (7) and is only
/// meaningful when [unit] is [RepeatUnit.week]. An empty set means "the same
/// weekday as the first occurrence".
class RepeatRule {
  const RepeatRule({
    this.unit = RepeatUnit.none,
    this.interval = 1,
    this.weekdays = const {},
    this.endType = RepeatEnd.never,
    this.endDate,
    this.endCount,
  });

  static const RepeatRule none = RepeatRule();

  final RepeatUnit unit;
  final int interval;
  final Set<int> weekdays;
  final RepeatEnd endType;
  final DateTime? endDate;
  final int? endCount;

  bool get repeats => unit != RepeatUnit.none;

  /// Interval is always at least 1.
  int get safeInterval => interval < 1 ? 1 : interval;

  RepeatRule copyWith({
    RepeatUnit? unit,
    int? interval,
    Set<int>? weekdays,
    RepeatEnd? endType,
    DateTime? endDate,
    int? endCount,
    bool clearEndDate = false,
    bool clearEndCount = false,
  }) {
    return RepeatRule(
      unit: unit ?? this.unit,
      interval: interval ?? this.interval,
      weekdays: weekdays ?? this.weekdays,
      endType: endType ?? this.endType,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      endCount: clearEndCount ? null : (endCount ?? this.endCount),
    );
  }

  Map<String, Object?> toMap() => {
        'unit': unit.name,
        'interval': safeInterval,
        'weekdays': (weekdays.toList()..sort()),
        'endType': endType.name,
        'endDate': endDate?.toIso8601String(),
        'endCount': endCount,
      };

  factory RepeatRule.fromMap(Map<String, dynamic>? map) {
    if (map == null) return RepeatRule.none;
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) {
      for (final v in values) {
        if (v.name == name) return v;
      }
      return fallback;
    }

    return RepeatRule(
      unit: pick(RepeatUnit.values, map['unit'], RepeatUnit.none),
      interval: (map['interval'] as num?)?.toInt() ?? 1,
      weekdays: ((map['weekdays'] as List<dynamic>?) ?? const [])
          .map((e) => (e as num).toInt())
          .where((e) => e >= 1 && e <= 7)
          .toSet(),
      endType: pick(RepeatEnd.values, map['endType'], RepeatEnd.never),
      endDate: map['endDate'] != null
          ? DateTime.tryParse(map['endDate'] as String)
          : null,
      endCount: (map['endCount'] as num?)?.toInt(),
    );
  }

  /// Short description for the UI, e.g. "Every 2 weeks on Mon, Wed".
  String describe() {
    if (!repeats) return 'Does not repeat';
    final n = safeInterval;
    String base;
    switch (unit) {
      case RepeatUnit.none:
        return 'Does not repeat';
      case RepeatUnit.day:
        base = n == 1 ? 'Every day' : 'Every $n days';
      case RepeatUnit.week:
        base = n == 1 ? 'Every week' : 'Every $n weeks';
        if (weekdays.isNotEmpty) {
          final days = (weekdays.toList()..sort())
              .map((d) => _weekdayShort[d - 1])
              .join(', ');
          base = '$base on $days';
        }
      case RepeatUnit.month:
        base = n == 1 ? 'Every month' : 'Every $n months';
      case RepeatUnit.year:
        base = n == 1 ? 'Every year' : 'Every $n years';
    }
    switch (endType) {
      case RepeatEnd.never:
        return base;
      case RepeatEnd.onDate:
        if (endDate == null) return base;
        final d = endDate!;
        return '$base, until ${d.year}-${_two(d.month)}-${_two(d.day)}';
      case RepeatEnd.afterCount:
        if (endCount == null) return base;
        return '$base, $endCount times';
    }
  }

  @override
  bool operator ==(Object other) =>
      other is RepeatRule &&
      other.unit == unit &&
      other.safeInterval == safeInterval &&
      _setEquals(other.weekdays, weekdays) &&
      other.endType == endType &&
      other.endDate == endDate &&
      other.endCount == endCount;

  @override
  int get hashCode => Object.hash(unit, safeInterval,
      Object.hashAll((weekdays.toList()..sort())), endType, endDate, endCount);
}

String _two(int v) => v.toString().padLeft(2, '0');

bool _setEquals(Set<int> a, Set<int> b) =>
    a.length == b.length && a.containsAll(b);
