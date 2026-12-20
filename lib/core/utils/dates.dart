String _two(int n) => n.toString().padLeft(2, '0');

/// Local calendar date key, e.g. 2026-12-20.
String dateKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String weekdayShort(DateTime d) => _weekdays[d.weekday - 1].substring(0, 3);
String longDate(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';

String clock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = s % 60;
  return h > 0 ? '${_two(h)}:${_two(m)}:${_two(r)}' : '${_two(m)}:${_two(r)}';
}

String greeting(DateTime now) =>
    now.hour < 12 ? 'Good morning' : (now.hour < 18 ? 'Good afternoon' : 'Good evening');
