import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/quizzes/presentation/relative_time.dart";

void main() {
  final now = DateTime(2026, 3, 31, 12);

  test("relativeTime picks the unit by elapsed time", () {
    final cases = <(Duration, RelativeTimeUnit, int)>[
      (const Duration(seconds: 30), RelativeTimeUnit.now, 0),
      (const Duration(minutes: 1), RelativeTimeUnit.minutes, 1),
      (const Duration(minutes: 59), RelativeTimeUnit.minutes, 59),
      (const Duration(minutes: 60), RelativeTimeUnit.hours, 1),
      (const Duration(hours: 23), RelativeTimeUnit.hours, 23),
      (const Duration(hours: 24), RelativeTimeUnit.days, 1),
      (const Duration(days: 6), RelativeTimeUnit.days, 6),
      (const Duration(days: 7), RelativeTimeUnit.weeks, 1),
      (const Duration(days: 29), RelativeTimeUnit.weeks, 4),
      (const Duration(days: 30), RelativeTimeUnit.months, 1),
    ];

    for (final (elapsed, unit, count) in cases) {
      expect(relativeTime(now.subtract(elapsed), now), (unit: unit, count: count), reason: "elapsed: $elapsed");
    }
  });

  test("relativeTime treats future dates as now", () {
    final future = now.add(const Duration(minutes: 5));

    expect(relativeTime(future, now), (unit: RelativeTimeUnit.now, count: 0));
  });
}
