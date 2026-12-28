/// Calendar days, without times.
DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime? parseDay(Object? s) =>
    s is String && s.isNotEmpty ? DateTime.tryParse(s) : null;

const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December', //
];

String shortDay(DateTime d, DateTime today) => switch (daysBetween(today, d)) {
  0 => 'Today',
  1 => 'Tomorrow',
  -1 => 'Yesterday',
  _ =>
    '${weekdayNames[d.weekday - 1]} ${d.day} '
        '${monthNames[d.month - 1].substring(0, 3)}'
        '${d.year == today.year ? '' : ' ${d.year}'}',
};

String minutes(int m) => m < 60
    ? '${m}m'
    : m % 60 == 0
    ? '${m ~/ 60}h'
    : '${m ~/ 60}h ${m % 60}m';

String clockText(int minuteOfDay) =>
    '${(minuteOfDay ~/ 60).toString().padLeft(2, '0')}:'
    '${(minuteOfDay % 60).toString().padLeft(2, '0')}';
