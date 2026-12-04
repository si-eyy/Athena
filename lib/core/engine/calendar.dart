/// Calendar dates and periods. No time zones: a date is a date.
library;

/// A calendar date with no time or zone.
class CalendarDate implements Comparable<CalendarDate> {
  const CalendarDate(this.year, this.month, this.day);

  factory CalendarDate.fromDateTime(DateTime d) =>
      CalendarDate(d.year, d.month, d.day);

  /// Parses `YYYY-MM-DD`.
  factory CalendarDate.parse(String iso) {
    final p = iso.split('-');
    return CalendarDate(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// Monday is 1 and Sunday is 7.
  int get weekday => _utc.weekday;

  CalendarDate addDays(int n) =>
      CalendarDate.fromDateTime(_utc.add(Duration(days: n)));

  /// Whole days from this date to [other] (negative when [other] is earlier).
  int daysUntil(CalendarDate other) => other._utc.difference(_utc).inDays;

  bool operator <(CalendarDate o) => compareTo(o) < 0;
  bool operator <=(CalendarDate o) => compareTo(o) <= 0;
  bool operator >(CalendarDate o) => compareTo(o) > 0;
  bool operator >=(CalendarDate o) => compareTo(o) >= 0;

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// Number of days in a calendar month (handles leap years).
int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

enum PeriodType { daily, weekly, monthly }

/// A day, a week (default Monday to Sunday), or a calendar month.
class Period {
  const Period({
    required this.type,
    required this.start,
    required this.endInclusive,
  });

  factory Period.containing(
    PeriodType type,
    CalendarDate anchor, {
    int weekStartsOn = DateTime.monday,
  }) {
    switch (type) {
      case PeriodType.daily:
        return Period(type: type, start: anchor, endInclusive: anchor);
      case PeriodType.weekly:
        final offset = (anchor.weekday - weekStartsOn + 7) % 7;
        final start = anchor.addDays(-offset);
        return Period(type: type, start: start, endInclusive: start.addDays(6));
      case PeriodType.monthly:
        return Period(
          type: type,
          start: CalendarDate(anchor.year, anchor.month, 1),
          endInclusive: CalendarDate(
            anchor.year,
            anchor.month,
            daysInMonth(anchor.year, anchor.month),
          ),
        );
    }
  }

  final PeriodType type;
  final CalendarDate start;
  final CalendarDate endInclusive;

  int get daysInPeriod => start.daysUntil(endInclusive) + 1;

  /// Days in the calendar month that contains [start]. Used for budget
  /// conversion between period types.
  int get daysInStartMonth => daysInMonth(start.year, start.month);

  bool contains(CalendarDate d) => d >= start && d <= endInclusive;
}
