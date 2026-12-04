import 'package:athena/core/engine/engine.dart';

/// Display formatting for dates. Money and percents are formatted by the
/// engine. TODO: move to intl when l10n is set up.
abstract final class AppFormat {
  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// 21 September, 2026
  static String date(CalendarDate d) =>
      '${d.day} ${_months[d.month - 1]}, ${d.year}';
}
