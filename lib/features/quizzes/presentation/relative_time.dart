/// Unit used to show how long ago something happened, for example "3 days ago".
enum RelativeTimeUnit { now, minutes, hours, days, weeks, months }

({RelativeTimeUnit unit, int count}) relativeTime(DateTime date, DateTime now) {
  final difference = now.difference(date);
  return switch (difference.inMinutes) {
    < 1 => (unit: RelativeTimeUnit.now, count: 0),
    < 60 => (unit: RelativeTimeUnit.minutes, count: difference.inMinutes), // 1 hour
    < 1440 => (unit: RelativeTimeUnit.hours, count: difference.inHours), // 24 hours
    < 10080 => (unit: RelativeTimeUnit.days, count: difference.inDays), // 7 days
    < 43200 => (unit: RelativeTimeUnit.weeks, count: difference.inDays ~/ 7), // 30 days
    _ => (unit: RelativeTimeUnit.months, count: difference.inDays ~/ 30),
  };
}
