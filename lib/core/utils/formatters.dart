/// Indian-style money formatting: 4350 -> ₹4,350, 125000 -> ₹1,25,000.
extension RupeeFormat on num {
  String get rupee {
    final isNegative = this < 0;
    final value = abs();
    final hasPaise = value % 1 != 0;
    final whole = value.truncate().toString();

    String grouped;
    if (whole.length <= 3) {
      grouped = whole;
    } else {
      final last3 = whole.substring(whole.length - 3);
      var rest = whole.substring(0, whole.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      grouped = '${parts.join(',')},$last3';
    }

    final paise =
        hasPaise ? '.${((value % 1) * 100).round().toString().padLeft(2, '0')}' : '';
    return '${isNegative ? '-' : ''}₹$grouped$paise';
  }
}

/// Short, readable date labels without adding the `intl` dependency.
class DateLabels {
  DateLabels._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// e.g. "Fri, 12 Dec 2026"
  static String full(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} ${date.year}';

  /// e.g. "12 Dec"
  static String short(DateTime date) => '${date.day} ${_months[date.month - 1]}';

  static String weekday(DateTime date) => _weekdays[date.weekday - 1];

  /// e.g. "10:42 AM"
  static String time(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// "Today, 10:42 AM" / "2 Dec, 10:42 AM"
  static String relative(DateTime date) {
    final now = DateTime.now();
    final day = isSameDay(date, now) ? 'Today' : short(date);
    return '$day, ${time(date)}';
  }
}
