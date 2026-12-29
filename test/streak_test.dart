import 'package:flutter_application_1/models/streak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final wednesday = DateTime(2026, 12, 16, 18);
  List<DateTime> days(List<int> december) =>
      [for (final d in december) DateTime(2026, 12, d)];

  test('weeks start on Sunday', () {
    expect(weekStart(wednesday), DateTime(2026, 12, 13));
    expect(weekStart(DateTime(2026, 12, 13)), DateTime(2026, 12, 13));
    expect(weekStart(DateTime(2026, 12, 12)), DateTime(2026, 12, 6));
  });

  test('counts the weeks in a row that reached the goal', () {
    // One this week, two each in the two before, and one before that.
    final log = days([14, 7, 9, 1, 3]) + [DateTime(2026, 11, 24)];
    final s = WeekStreak(log, wednesday, 2);
    expect(s.done, 1);
    expect(s.weeks, 2); // this week isn't lost yet
    expect(WeekStreak(log + days([15]), wednesday, 2).weeks, 3);
    expect(WeekStreak(log, wednesday, 1).weeks, 4);
    expect(WeekStreak(log, wednesday, 3).weeks, 0);
    expect(WeekStreak(log + days([18]), wednesday, 2).done, 1); // the future
    expect(WeekStreak(const [], wednesday, 3).weeks, 0);
  });
}
