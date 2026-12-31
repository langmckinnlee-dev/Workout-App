import 'dart:math' as math;

import 'cardio.dart';
import 'exercise_library.dart';
import 'history.dart';
import 'muscle.dart';
import 'streak.dart';
import 'workout.dart';
import 'workout_summary.dart';

/// Badges that belong together, in the order they are shown.
enum BadgeGroup {
  days('Showing up'),
  weeks('Staying with it', 'Weeks in a row, so rest days are fine.'),
  weight('Total weight', 'Everything you ever lifted, added up.'),
  plates('Plates', 'The heaviest rep of any exercise.'),
  bigLifts(
      'The big lifts',
      'With a barbell. For the ones about your body weight, enter it in '
          'Settings.'),
  reps('Reps and sets'),
  body('Your own body'),
  cardio('Cardio', "Pauses don't count."),
  muscles('Every muscle', 'Counts sets that mainly work the muscle.'),
  variety('Trying things'),
  records('Getting better'),
  dates('Special days'),
  habits('Good habits');

  const BadgeGroup(this.title, [this.note]);

  final String title;
  final String? note;
}

/// How hard a badge is to get.
enum BadgeLevel {
  easy('Easy'),
  medium('Medium'),
  hard('Hard'),
  legend('Legend');

  const BadgeLevel(this.label);

  final String label;
}

/// What is counted for a badge.
enum _Count {
  days,
  weeksInARow,
  weight,
  heaviest,
  bench,
  squat,
  deadlift,
  press,
  benchToBody(isRatio: true),
  squatToBody(isRatio: true),
  deadliftToBody(isRatio: true),
  bigThree,
  bigThreeTotal,
  reps,
  sets,
  repsInSet,
  setsInDay,
  sameSets,
  pullUps,
  pullUpsInSet,
  pullUpWeight,
  pushUps,
  pushUpsInSet,
  dipsInSet,
  legRaisesInSet,
  plankSeconds,
  cardioDays,
  cardioMinutes, // in one go
  cardioHours,
  runKilometers, // in one go
  runMiles, // in one go
  miles,
  runDays,
  bikeDays,
  stairDays,
  rowDays,
  swimDays,
  ropeDays,
  triathlon,
  chest,
  back,
  shoulders,
  arms,
  core,
  legs,
  calves,
  forearms,
  legDays,
  pushPullLegs,
  regionsInWeek,
  muscles,
  exercises,
  equipment,
  exercisesInDay,
  ownExercises,
  oneSideSets,
  daysOfOneExercise,
  kettlebellSets,
  records,
  recordsInDay,
  recordMonths,
  stronger(isRatio: true),
  failedThenLifted,
  comebacks,
  newYear,
  halloween,
  friday13,
  mondays,
  weekends,
  weekdays,
  seasons,
  monthsInYear,
  daysSinceFirst,
  easyExercises,
  timedRests,
  notes;

  const _Count({this.isRatio = false});

  /// "1 of 2" would say nothing about these.
  final bool isRatio;
}

/// Something to reach. [value] is how far the user is.
class WorkoutBadge {
  const WorkoutBadge._(this.group, this._count, this.title, this.target,
      this.task, this.level, this.value, this.legends, this.again);

  final BadgeGroup group;
  final _Count _count;
  final String title;
  final double target;

  /// What to do for it, e.g. "Work out on 10 days".
  final String task;
  final BadgeLevel level;
  final double value;

  /// How often every badge of the group was earned.
  final int legends;

  /// The [value] since the last time that happened. The same if it never did.
  final double again;

  bool get isEarned => value >= target;
  bool get isEarnedAgain => again >= target;
  double get progress => (value / target).clamp(0, 1);

  /// "37 of 50", or null if it's either done or not.
  String? get progressText => _progressText(value);
  String? get againText => _progressText(again);

  String? _progressText(double value) {
    if (_count.isRatio || target % 1 != 0) {
      return '${((value / target).clamp(0, 1) * 100).floor()}%';
    }
    return target == 1
        ? null
        : '${formatNumber(value.floor())} of ${formatNumber(target)}';
  }
}

const _easy = BadgeLevel.easy;
const _medium = BadgeLevel.medium;
const _hard = BadgeLevel.hard;
const _legend = BadgeLevel.legend;

/// Every group needs at least 10, one for each [TrophyColor].
const Map<BadgeGroup, List<(_Count, String, double, String, BadgeLevel)>>
    _badges = {
  BadgeGroup.days: [
    (_Count.days, 'First step', 1, 'Log your first workout', _easy),
    (_Count.days, 'High five', 5, 'Work out on 5 days', _easy),
    (_Count.days, 'Getting going', 10, 'Work out on 10 days', _easy),
    (_Count.days, 'Quarter century', 25, 'Work out on 25 days', _medium),
    (_Count.days, 'Regular', 50, 'Work out on 50 days', _medium),
    (_Count.days, 'Hundred club', 100, 'Work out on 100 days', _hard),
    (_Count.days, 'Part of the furniture', 250, 'Work out on 250 days', _hard),
    (_Count.days, 'Five hundred strong', 500, 'Work out on 500 days', _legend),
    (_Count.days, 'Seven-fifty', 750, 'Work out on 750 days', _legend),
    (_Count.days, 'Living legend', 1000, 'Work out on 1,000 days', _legend),
  ],
  BadgeGroup.weeks: [
    (_Count.weeksInARow, 'Back for more', 2, 'Work out 2 weeks in a row', _easy),
    (_Count.weeksInARow, 'One month strong', 4, 'Work out 4 weeks in a row', _easy),
    (_Count.weeksInARow, 'Two months in', 8, 'Work out 8 weeks in a row', _medium),
    (_Count.weeksInARow, 'Habit formed', 12, 'Work out 12 weeks in a row', _medium),
    (_Count.weeksInARow, 'Sweet sixteen', 16, 'Work out 16 weeks in a row', _medium),
    (_Count.weeksInARow, 'Half a year', 26, 'Work out 26 weeks in a row', _hard),
    (_Count.weeksInARow, 'Three seasons', 39, 'Work out 39 weeks in a row', _hard),
    (_Count.weeksInARow, 'Whole year', 52, 'Work out 52 weeks in a row', _hard),
    (_Count.weeksInARow, 'Year and a half', 78, 'Work out 78 weeks in a row', _legend),
    (_Count.weeksInARow, 'Two years deep', 104, 'Work out 104 weeks in a row', _legend),
  ],
  // What things weigh is rounded. The planes and rockets are ready for takeoff.
  BadgeGroup.weight: [
    (_Count.weight, 'Piano mover', 1000, 'Lift 1,000 lb in total, as much as a grand piano', _easy),
    (_Count.weight, 'First ton', 2000, 'Lift 2,000 lb in total', _easy),
    (_Count.weight, 'Car lifter', 4000, 'Lift 4,000 lb in total, as much as a car', _easy),
    (_Count.weight, 'Elephant in the room', 12000, 'Lift 12,000 lb in total, as much as an elephant', _easy),
    (_Count.weight, 'Dino might', 15000, 'Lift 15,000 lb in total, as much as a T. rex', _easy),
    (_Count.weight, 'Back to school', 24000, 'Lift 24,000 lb in total, as much as a school bus', _easy),
    (_Count.weight, 'Truckload', 50000, 'Lift 50,000 lb in total', _medium),
    (_Count.weight, 'Keep on trucking', 80000, 'Lift 80,000 lb in total, as much as a fully loaded semi truck', _medium),
    (_Count.weight, 'The whole herd', 120000, 'Lift 120,000 lb in total, as much as 10 elephants', _medium),
    (_Count.weight, 'Tank top', 147000, 'Lift 147,000 lb in total, as much as an Abrams tank', _medium),
    (_Count.weight, 'Cleared for takeoff', 174000, 'Lift 174,000 lb in total, as much as a full Boeing 737', _medium),
    (_Count.weight, 'Whale lifter', 300000, 'Lift 300,000 lb in total, as much as a blue whale', _medium),
    (_Count.weight, 'Full steam ahead', 400000, 'Lift 400,000 lb in total, as much as a freight locomotive', _hard),
    (_Count.weight, 'Lady Liberty', 560000, 'Lift 560,000 lb in total, as much as the Statue of Liberty', _hard),
    (_Count.weight, 'Out of this world', 925000, 'Lift 925,000 lb in total, as much as the International Space Station', _hard),
    (_Count.weight, 'Millionaire', 1000000, 'Lift 1,000,000 lb in total', _hard),
    (_Count.weight, 'Whale of a time', 3000000, 'Lift 3,000,000 lb in total, as much as 10 blue whales', _legend),
    (_Count.weight, 'Lift-off', 4500000, 'Lift 4,500,000 lb in total, as much as a Space Shuttle at launch', _legend),
    (_Count.weight, 'To the moon', 6200000, 'Lift 6,200,000 lb in total, as much as the Saturn V moon rocket', _legend),
    (_Count.weight, 'Eight figures', 10000000, 'Lift 10,000,000 lb in total', _legend),
    (_Count.weight, 'Iron lady', 22000000, 'Lift 22,000,000 lb in total, as much as the Eiffel Tower', _legend),
  ],
  // From two plates on, every 30 lb.
  BadgeGroup.plates: [
    (_Count.heaviest, 'One plate', 135, 'Lift 135 lb in one rep', _easy),
    (_Count.heaviest, 'Two plates', 225, 'Lift 225 lb in one rep', _medium),
    (_Count.heaviest, 'Two plates and change', 255, 'Lift 255 lb in one rep', _medium),
    (_Count.heaviest, 'Knocking on three', 285, 'Lift 285 lb in one rep', _medium),
    (_Count.heaviest, 'Three plates', 315, 'Lift 315 lb in one rep', _hard),
    (_Count.heaviest, 'Three plates and change', 345, 'Lift 345 lb in one rep', _hard),
    (_Count.heaviest, 'Knocking on four', 375, 'Lift 375 lb in one rep', _hard),
    (_Count.heaviest, 'Four plates', 405, 'Lift 405 lb in one rep', _hard),
    (_Count.heaviest, 'Four plates and change', 435, 'Lift 435 lb in one rep', _legend),
    (_Count.heaviest, 'Knocking on five', 465, 'Lift 465 lb in one rep', _legend),
    (_Count.heaviest, 'Five plates', 495, 'Lift 495 lb in one rep', _legend),
  ],
  BadgeGroup.bigLifts: [
    (_Count.bigThree, 'Big three', 3, 'Log a bench press, a squat and a deadlift', _easy),
    (_Count.bench, 'Bench mark', 135, 'Bench press 135 lb', _medium),
    (_Count.bench, 'Two-plate bench', 225, 'Bench press 225 lb', _hard),
    (_Count.bench, 'Bench boss', 315, 'Bench press 315 lb', _legend),
    (_Count.squat, 'Squat squad', 135, 'Squat 135 lb', _medium),
    (_Count.squat, 'Deep strength', 225, 'Squat 225 lb', _hard),
    (_Count.squat, 'Quadzilla', 315, 'Squat 315 lb', _hard),
    (_Count.squat, 'Squat royalty', 405, 'Squat 405 lb', _legend),
    (_Count.deadlift, 'Off the floor', 135, 'Deadlift 135 lb', _easy),
    (_Count.deadlift, 'Floor it', 225, 'Deadlift 225 lb', _medium),
    (_Count.deadlift, 'Grip and rip', 315, 'Deadlift 315 lb', _hard),
    (_Count.deadlift, "Gravity's rival", 405, 'Deadlift 405 lb', _legend),
    (_Count.press, 'Over the top', 95, 'Overhead press 95 lb', _medium),
    (_Count.press, "Sky's the limit", 135, 'Overhead press 135 lb', _hard),
    (_Count.benchToBody, 'Lifting myself', 1, 'Bench press your own body weight', _hard),
    (_Count.squatToBody, 'One and a half', 1.5, 'Squat 1.5 times your body weight', _hard),
    (_Count.deadliftToBody, 'Double up', 2, 'Deadlift twice your body weight', _legend),
    (_Count.bigThreeTotal, 'Halfway to a thousand', 500, 'Get 500 lb from your best bench press, squat and deadlift added up', _medium),
    (_Count.bigThreeTotal, 'Thousand-pound club', 1000, 'Get 1,000 lb from your best bench press, squat and deadlift added up', _legend),
  ],
  BadgeGroup.reps: [
    (_Count.reps, 'Rep rookie', 1000, 'Do 1,000 reps in total', _easy),
    (_Count.reps, 'Ten thousand strong', 10000, 'Do 10,000 reps in total', _medium),
    (_Count.reps, 'Fifty grand', 50000, 'Do 50,000 reps in total', _hard),
    (_Count.reps, 'Six figures', 100000, 'Do 100,000 reps in total', _legend),
    (_Count.repsInSet, 'Twenty club', 20, 'Do 20 reps in one set', _easy),
    (_Count.sets, 'A hundred sets', 100, 'Finish 100 sets', _easy),
    (_Count.sets, 'Set in stone', 1000, 'Finish 1,000 sets', _medium),
    (_Count.sets, 'Set for life', 5000, 'Finish 5,000 sets', _hard),
    (_Count.setsInDay, 'Full shift', 20, 'Finish 20 sets in one workout', _medium),
    (_Count.sameSets, 'Five by five', 5, 'Do 5 sets of 5 or more reps with the same weight', _medium),
  ],
  BadgeGroup.body: [
    (_Count.pullUps, 'Chin over bar', 1, 'Do your first pull-up or chin-up', _medium),
    (_Count.pullUpsInSet, 'Double digits', 10, 'Do 10 pull-ups in one set', _hard),
    (_Count.pullUpsInSet, 'Bar star', 20, 'Do 20 pull-ups in one set', _legend),
    (_Count.pullUps, 'Pull-up centurion', 100, 'Do 100 pull-ups in total', _medium),
    (_Count.pullUpWeight, 'Extra baggage', 25, 'Do a pull-up with 25 lb added', _hard),
    (_Count.pullUpWeight, 'Plate date', 45, 'Do a pull-up with 45 lb added', _legend),
    (_Count.pushUpsInSet, 'Drop and give me 20', 20, 'Do 20 push-ups in one set', _medium),
    (_Count.pushUpsInSet, 'Push-up pro', 50, 'Do 50 push-ups in one set', _hard),
    (_Count.pushUps, 'A thousand push-ups', 1000, 'Do 1,000 push-ups in total', _medium),
    (_Count.dipsInSet, 'Dip dip hooray', 10, 'Do 10 dips in one set', _medium),
    (_Count.legRaisesInSet, 'Hang tough', 15, 'Do 15 hanging leg raises in one set', _hard),
    (_Count.plankSeconds, 'Steady as a plank', 60, 'Hold a plank for 60 seconds', _easy),
  ],
  BadgeGroup.cardio: [
    (_Count.cardioDays, 'Heart starter', 1, 'Log your first cardio', _easy),
    (_Count.cardioMinutes, 'Half-hour hero', 30, 'Do 30 minutes of cardio in one go', _easy),
    (_Count.cardioMinutes, 'Hour of power', 60, 'Do 60 minutes of cardio in one go', _medium),
    (_Count.cardioHours, 'Warm engine', 5, 'Do 5 hours of cardio in total', _medium),
    (_Count.cardioHours, 'Around the clock', 24, 'Do 24 hours of cardio in total', _hard),
    (_Count.cardioHours, 'Hundred-hour heart', 100, 'Do 100 hours of cardio in total', _legend),
    (_Count.runKilometers, 'Five K', 5, 'Run 5 km in one go', _medium),
    (_Count.runKilometers, 'Ten K', 10, 'Run 10 km in one go', _hard),
    (_Count.runMiles, 'Half marathon', 13.1, 'Run 13.1 miles in one go', _legend),
    (_Count.miles, 'Marathon in pieces', 26.2, 'Go 26.2 miles in total', _medium),
    (_Count.miles, 'Hundred miler', 100, 'Go 100 miles in total', _hard),
    (_Count.miles, 'Road trip', 500, 'Go 500 miles in total', _legend),
    (_Count.runDays, 'On the run', 10, 'Go for a run on 10 days', _medium),
    (_Count.bikeDays, 'Pedal power', 10, 'Ride the bike on 10 days', _medium),
    (_Count.stairDays, 'Stairway to heaven', 10, 'Use the stair climber on 10 days', _medium),
    (_Count.rowDays, 'Row your boat', 10, 'Use the rowing machine on 10 days', _medium),
    (_Count.swimDays, 'Making waves', 10, 'Go swimming on 10 days', _medium),
    (_Count.ropeDays, 'Skipping class', 10, 'Jump rope on 10 days', _medium),
    (_Count.triathlon, 'Tri it', 3, 'Run, bike and swim in the same week', _hard),
  ],
  BadgeGroup.muscles: [
    (_Count.pushPullLegs, 'Push, pull, legs', 3, 'Train push, pull and legs in one week', _easy),
    (_Count.regionsInWeek, 'Head to toe', 6, 'Train chest, back, shoulders, arms, core and legs in one week', _medium),
    (_Count.muscles, 'Full tour', 20, 'Train all 20 muscles in the app at least once', _medium),
    (_Count.legDays, 'Friend of leg day', 25, 'Do 25 leg workouts', _medium),
    (_Count.calves, 'Calf raiser', 100, 'Finish 100 sets for your calves', _medium),
    (_Count.forearms, 'Firm handshake', 100, 'Finish 100 sets for your forearms', _medium),
    (_Count.chest, 'Treasure chest', 250, 'Finish 250 sets for your chest', _hard),
    (_Count.back, 'Got your back', 250, 'Finish 250 sets for your back', _hard),
    (_Count.shoulders, 'Shoulder season', 250, 'Finish 250 sets for your shoulders', _hard),
    (_Count.arms, 'Sleeve stretcher', 250, 'Finish 250 sets for your arms', _hard),
    (_Count.core, 'Core values', 250, 'Finish 250 sets for your core', _hard),
    (_Count.legs, 'Tree trunks', 250, 'Finish 250 sets for your legs', _hard),
  ],
  BadgeGroup.variety: [
    (_Count.exercises, 'Curious', 10, 'Try 10 different exercises', _easy),
    (_Count.exercises, 'Explorer', 25, 'Try 25 different exercises', _medium),
    (_Count.exercises, 'Seen it all', 50, 'Try 50 different exercises', _hard),
    (_Count.exercises, 'Walking encyclopedia', 75, 'Try 75 different exercises', _legend),
    (_Count.equipment, 'Toolbox', 5, 'Use 5 kinds of equipment', _easy),
    (_Count.equipment, 'Gym inventory', 10, 'Use 10 kinds of equipment', _hard),
    (_Count.exercisesInDay, 'Mix master', 8, 'Do 8 different exercises in one workout', _medium),
    (_Count.ownExercises, 'One of a kind', 1, "Do an exercise that wasn't in the app's list", _easy),
    (_Count.oneSideSets, 'One side at a time', 50, 'Finish 50 sets with each side on its own', _medium),
    (_Count.daysOfOneExercise, 'Creature of habit', 50, 'Do the same exercise on 50 days', _hard),
    (_Count.kettlebellSets, 'Swing by', 25, 'Finish 25 sets with a kettlebell', _medium),
  ],
  BadgeGroup.records: [
    (_Count.records, 'New best', 1, 'Beat your best in any exercise', _easy),
    (_Count.records, 'On the way up', 10, 'Beat your best 10 times', _medium),
    (_Count.records, 'On a roll', 25, 'Beat your best 25 times', _medium),
    (_Count.records, 'Record collector', 50, 'Beat your best 50 times', _hard),
    (_Count.records, 'Hall of fame', 100, 'Beat your best 100 times', _legend),
    (_Count.recordsInDay, 'Triple threat', 3, 'Beat your best in 3 exercises in one workout', _hard),
    (_Count.stronger, 'Half again', 1.5, 'Lift 1.5 times what you started with in any exercise', _medium),
    (_Count.stronger, 'Double trouble', 2, 'Lift twice what you started with in any exercise', _hard),
    (_Count.failedThenLifted, 'Unfinished business', 1, 'Lift a weight you once failed', _medium),
    (_Count.recordMonths, 'Still climbing', 3, 'Beat your best in the same exercise 3 months in a row', _hard),
  ],
  BadgeGroup.dates: [
    (_Count.comebacks, 'Welcome back', 1, 'Work out again after 2 weeks or more off', _easy),
    (_Count.mondays, 'Monday motivation', 10, 'Work out on 10 Mondays', _easy),
    (_Count.weekends, 'Weekend warrior', 10, 'Work out on 10 weekends', _medium),
    (_Count.weekdays, 'Any day will do', 7, 'Work out on every day of the week at least once', _medium),
    (_Count.newYear, "New Year's rep", 1, 'Work out on January 1', _medium),
    (_Count.halloween, 'Spooky sets', 1, 'Work out on October 31', _medium),
    (_Count.friday13, 'Lucky thirteen', 1, 'Work out on a Friday the 13th', _medium),
    (_Count.seasons, 'Four seasons', 4, 'Work out in spring, summer, fall and winter', _hard),
    (_Count.monthsInYear, 'Twelve for twelve', 12, 'Work out in every month of a year', _hard),
    (_Count.daysSinceFirst, 'Liftiversary', 365, 'Work out a year or more after your first workout', _hard),
  ],
  BadgeGroup.habits: [
    (_Count.notes, 'Note to self', 1, 'Leave a note on an exercise', _easy),
    (_Count.notes, 'Dear diary', 10, 'Leave a note on 10 different exercises', _easy),
    (_Count.notes, 'Open book', 25, 'Leave a note on 25 different exercises', _hard),
    (_Count.easyExercises, 'Easy does it', 10, 'Log 10 exercises that felt like a 5 or less', _medium),
    (_Count.easyExercises, 'Smooth operator', 50, 'Log 50 exercises that felt like a 5 or less', _medium),
    (_Count.easyExercises, 'Light touch', 100, 'Log 100 exercises that felt like a 5 or less', _hard),
    (_Count.timedRests, 'Take a breather', 10, 'Time your rest before 10 sets', _easy),
    (_Count.timedRests, 'Patience pays', 50, 'Time your rest before 50 sets', _medium),
    (_Count.timedRests, 'Well rested', 250, 'Time your rest before 250 sets', _hard),
    (_Count.timedRests, 'Rest assured', 1000, 'Time your rest before 1,000 sets', _legend),
  ],
};

/// What an exercise is, going by its name.
class _Traits {
  _Traits(String name) : _name = simpleName(name);

  final String _name;

  static final _byKey = <String, _Traits>{};
  static _Traits of(Exercise e) =>
      _byKey.putIfAbsent(e.key, () => _Traits(e.name));

  static final _helped = wordPattern(['assisted', 'negative', 'machine']);
  static final _pullUp =
      wordPattern(['pull up', 'pullup', 'chin up', 'chinup']);
  static final _pushUp = wordPattern(['push up', 'pushup']);
  static final _easierPushUp = wordPattern(['knee', 'wall']);
  static final _dip = wordPattern(['dip']);
  static final _run = wordPattern(['run', 'running', 'jog', 'jogging',
      'sprint', 'treadmill']);
  static final _walk = wordPattern(['walk', 'walking']);
  static final _bike = wordPattern(['bike', 'biking', 'cycling']);
  static final _stairs = wordPattern(['stair', 'stairmaster']);
  static final _row = wordPattern(['rowing', 'rower']);
  static final _swim = wordPattern(['swim', 'swimming']);
  static final _rope = wordPattern(['jump rope', 'skipping']);

  bool _is(RegExp words) => words.hasMatch(_name);

  late final bool _onYourOwn = !_is(_helped);
  late final bool pullUp = _onYourOwn && _is(_pullUp);
  late final bool pushUp = _onYourOwn && _is(_pushUp) && !_is(_easierPushUp);
  late final bool dip = _onYourOwn && _is(_dip) && !_name.contains('bench');
  late final bool legRaise =
      _name.contains('hanging') && _name.contains('raise');
  late final bool plank = _name.contains('plank');
  late final bool kettlebell = _name.contains('kettlebell');

  /// The kinds of cardio it is.
  late final List<_Count> cardio = [
    if (_is(_run) && !_is(_walk)) _Count.runDays,
    if (_is(_bike)) _Count.bikeDays,
    if (_is(_stairs)) _Count.stairDays,
    if (_is(_row)) _Count.rowDays,
    if (_is(_swim)) _Count.swimDays,
    if (_is(_rope)) _Count.ropeDays,
  ];

  /// Which of the big lifts it is, or null.
  late final _Count? bigLift = switch (_name) {
    'bench press' || 'bench' || 'barbell bench press' || 'flat bench press' =>
      _Count.bench,
    'back squat' || 'squat' || 'barbell squat' || 'barbell back squat' =>
      _Count.squat,
    'deadlift' ||
    'barbell deadlift' ||
    'conventional deadlift' ||
    'sumo deadlift' =>
      _Count.deadlift,
    'overhead press' ||
    'barbell overhead press' ||
    'standing overhead press' ||
    'military press' =>
      _Count.press,
    _ => null,
  };
}

/// How one exercise, with the same equipment, went up over time.
class _Climb {
  _Climb(this.best) : first = best.weight;

  ({double weight, int reps}) best;
  final double first;

  /// The month of the last record, and how many in a row had one.
  int month = -1;
  int months = 0;
}

final _presetNames = {for (final p in kPresetExercises) p.name.toLowerCase()};

/// The most sets of 5 or more reps with the same weight.
int _sameSets(List<SetEntry> sets) {
  var most = 0;
  for (final a in sets) {
    var same = 0;
    for (final b in sets) {
      if (b.reps >= 5 && b.weight == a.weight) same++;
    }
    most = math.max(most, same);
  }
  return most;
}

/// What was done on one day, while [_Counter] goes through its exercises.
class _Day {
  _Day(this.date);

  final DateTime date;
  final names = <String>{};
  final cardio = <_Count>{};
  final bests = <ComparableKey, ({double weight, int reps})>{};
  var sets = 0;
  var hadCardio = false;
}

/// How far the user is with everything that is counted, day by day.
class _Counter {
  _Counter(this.bodyWeights, this.weighed);

  final Map<DateTime, double> bodyWeights;

  /// The days of [bodyWeights], sorted.
  final List<DateTime> weighed;

  /// For each [_Count]. They never go down.
  final totals = List.filled(_Count.values.length, 0.0);
  void add(_Count count, [num n = 1]) => totals[count.index] += n;
  void most(_Count count, num n) {
    if (n > totals[count.index]) totals[count.index] = n.toDouble();
  }

  bool hasAll(BadgeGroup group) => _badges[group]!
      .every((b) => totals[b.$1.index] >= b.$3);

  double? bodyWeightOn(DateTime day) {
    final before = weighed.lastWhere((d) => !d.isAfter(day),
        orElse: () => weighed.first);
    return bodyWeights[before];
  }

  final names = <String, int>{}; // and on how many days
  final equipment = <String>{}, notes = <String>{};
  final muscles = <MuscleGroup>{};
  final weekdays = <int>{}, seasons = <int>{};
  final weekends = <DateTime>{};
  final monthsIn = <int, Set<int>>{};
  final climbs = <ComparableKey, _Climb>{};
  final failed = <ComparableKey, double>{}; // the lightest weight that didn't go up

  DateTime? firstDay, lastDay, week;
  var weeks = 0;
  final weekTypes = <_Count>{}, weekCardio = <_Count>{};
  final weekRegions = <BodyRegion>{};

  /// Adds a day, which has to be later than the ones before.
  void addDay(DateTime date, List<Exercise> exercises) {
    final done = <Exercise>[];
    for (final e in exercises) {
      // Failed attempts are remembered, even if nothing else was done.
      e.isDone ? done.add(e) : _rememberFailed(e);
    }
    if (done.isEmpty) return;

    _countDate(date);
    final day = _Day(date);
    for (final e in done) {
      _countExercise(e, day);
    }
    _countDay(day);
    _countTypes(done);
    _countRecords(day);
    _countBigThree();
  }

  void _rememberFailed(Exercise e) {
    for (final s in e.sets) {
      if (s.outcome == SetOutcome.missed && !s.hasWork && s.weight > 0) {
        failed.update(comparableKey(e), (w) => math.min(w, s.weight),
            ifAbsent: () => s.weight);
      }
    }
  }

  void _countDate(DateTime date) {
    add(_Count.days);
    if (lastDay case final last? when daysBetween(last, date) > 14) {
      add(_Count.comebacks);
    }
    lastDay = date;
    most(_Count.daysSinceFirst, daysBetween(firstDay ??= date, date));
    if (weekStart(date) case final start when start != week) {
      _startWeek(start);
    }
    weekdays.add(date.weekday);
    seasons.add(date.month % 12 ~/ 3);
    final months = (monthsIn[date.year] ??= {})..add(date.month);
    most(_Count.monthsInYear, months.length);
    if (date.month == 1 && date.day == 1) add(_Count.newYear);
    if (date.month == 10 && date.day == 31) add(_Count.halloween);
    if (date.weekday == DateTime.friday && date.day == 13) {
      add(_Count.friday13);
    }
    if (date.weekday == DateTime.monday) add(_Count.mondays);
    if (date.weekday >= DateTime.saturday) {
      // Its Saturday.
      weekends.add(DateTime(date.year, date.month,
          date.day - (date.weekday - DateTime.saturday)));
    }
  }

  void _startWeek(DateTime start) {
    final last = week;
    weeks = last != null && daysBetween(last, start) == 7 ? weeks + 1 : 1;
    most(_Count.weeksInARow, weeks);
    week = start;
    weekTypes.clear();
    weekCardio.clear();
    weekRegions.clear();
  }

  void _countExercise(Exercise e, _Day day) {
    final traits = _Traits.of(e);
    day.names.add(e.key);
    add(_Count.weight, e.volume);
    if (e.equipmentKey case final key?) equipment.add(key);
    if (e.note?.trim().isNotEmpty ?? false) notes.add(e.key);
    if (e.intensity <= 5) add(_Count.easyExercises);
    if (!_presetNames.contains(e.key)) add(_Count.ownExercises);

    final cardio = isCardio(e);
    if (cardio) _countCardio(e, traits, day);
    if (traits.plank) {
      for (final s in e.sets) {
        // Planks were logged as normal sets before there were holds.
        most(_Count.plankSeconds, s.holdSeconds ?? s.setSeconds ?? 0);
        most(_Count.plankSeconds, s.rightHoldSeconds ?? 0);
      }
    }
    if (e.isTimed) return;

    final sets = _countSets(e, traits, day);
    if (!cardio) _countMuscles(e, sets);
  }

  void _countCardio(Exercise e, _Traits traits, _Day day) {
    day.hadCardio = true;
    day.cardio.addAll(traits.cardio);
    add(_Count.cardioHours, e.seconds / 3600);
    most(_Count.cardioMinutes, e.seconds / 60);
    add(_Count.miles, e.meters / DistanceUnit.miles.inMeters);
    if (traits.cardio.contains(_Count.runDays)) {
      // 3.1 miles is a 5K too.
      double rounded(DistanceUnit unit) =>
          (e.meters / unit.inMeters * 10).round() / 10;
      most(_Count.runKilometers, rounded(DistanceUnit.kilometers));
      most(_Count.runMiles, rounded(DistanceUnit.miles));
    }
  }

  /// Returns how many sets had reps or were held.
  int _countSets(Exercise e, _Traits traits, _Day day) {
    final key = comparableKey(e);
    final failedBefore = failed[key] ?? double.infinity;
    var sets = 0;
    for (final s in e.sets) {
      if (!s.hasWork) continue;
      sets++;
      final weight = _countSet(s, e, traits, day.date);
      if (weight >= failedBefore) add(_Count.failedThenLifted);
    }
    most(_Count.sameSets, _sameSets(e.sets));
    _rememberFailed(e); // for the next workouts
    day.sets += sets;
    add(_Count.sets, sets);
    if (e.equipment == Equipment.kettlebell || traits.kettlebell) {
      add(_Count.kettlebellSets, sets);
    }
    if (heaviest(e.sets) case final best?) {
      final other = day.bests[key];
      if (other == null || isHeavier(best, other)) day.bests[key] = best;
    }
    return sets;
  }

  /// Returns the weight that was lifted, on the heavier side if there are two.
  double _countSet(SetEntry s, Exercise e, _Traits traits, DateTime date) {
    final helped =
        e.equipment == Equipment.machine || e.equipment == Equipment.band;
    final right = s.rightReps ?? 0;
    final all = s.reps + right;
    final longest = math.max(s.reps, right);
    final weight = math.max(s.reps > 0 ? s.weight : 0.0,
        right > 0 ? s.rightWeight ?? 0.0 : 0.0);
    add(_Count.reps, all);
    most(_Count.repsInSet, longest);
    most(_Count.heaviest, weight);
    if (s.isUnilateral) add(_Count.oneSideSets);
    if ((s.restSeconds ?? 0) > 0) add(_Count.timedRests);
    if (traits.pullUp && !helped) {
      add(_Count.pullUps, all);
      most(_Count.pullUpsInSet, longest);
      if (e.bodyweight) most(_Count.pullUpWeight, weight);
    }
    if (traits.pushUp && !helped) {
      add(_Count.pushUps, all);
      most(_Count.pushUpsInSet, longest);
    }
    if (traits.dip && !helped) most(_Count.dipsInSet, longest);
    if (traits.legRaise) most(_Count.legRaisesInSet, longest);
    _countBigLift(e, traits, weight, date);
    return weight;
  }

  void _countBigLift(
      Exercise e, _Traits traits, double weight, DateTime date) {
    final lift = traits.bigLift;
    final isBarbell = e.equipment == null ||
        e.equipment == Equipment.barbell ||
        (e.equipment == Equipment.trapBar && lift == _Count.deadlift);
    if (lift == null || !isBarbell || e.bodyweight) return;
    most(lift, weight);
    final ratio = switch (lift) {
      _Count.bench => _Count.benchToBody,
      _Count.squat => _Count.squatToBody,
      _Count.deadlift => _Count.deadliftToBody,
      _ => null,
    };
    if (ratio != null && weighed.isNotEmpty) {
      most(ratio, weight / bodyWeightOn(date)!);
    }
  }

  void _countMuscles(Exercise e, int sets) {
    final worked = targetOf(e)?.primary ?? const <MuscleGroup>[];
    muscles.addAll(worked);
    final regions = worked.length == 1
        ? [worked.first.region]
        : {for (final m in worked) m.region};
    weekRegions.addAll(regions);
    for (final region in regions) {
      add(
          switch (region) {
            BodyRegion.chest => _Count.chest,
            BodyRegion.back => _Count.back,
            BodyRegion.shoulders => _Count.shoulders,
            BodyRegion.arms => _Count.arms,
            BodyRegion.core => _Count.core,
            BodyRegion.legs => _Count.legs,
          },
          sets);
    }
    if (worked.contains(MuscleGroup.calves)) add(_Count.calves, sets);
    if (worked.contains(MuscleGroup.forearms)) add(_Count.forearms, sets);
  }

  /// What the whole day adds up to.
  void _countDay(_Day day) {
    for (final name in day.names) {
      most(_Count.daysOfOneExercise,
          names.update(name, (n) => n + 1, ifAbsent: () => 1));
    }
    most(_Count.exercises, names.length);
    most(_Count.equipment, equipment.length);
    most(_Count.notes, notes.length);
    most(_Count.muscles, muscles.length);
    most(_Count.weekdays, weekdays.length);
    most(_Count.weekends, weekends.length);
    most(_Count.seasons, seasons.length);
    most(_Count.exercisesInDay, day.names.length);
    most(_Count.setsInDay, day.sets);
    most(_Count.regionsInWeek, weekRegions.length);
    if (day.hadCardio) add(_Count.cardioDays);
    day.cardio.forEach(add);
    weekCardio.addAll(day.cardio.where((c) =>
        c == _Count.runDays || c == _Count.bikeDays || c == _Count.swimDays));
    most(_Count.triathlon, weekCardio.length);
  }

  /// Push, pull and leg days.
  void _countTypes(List<Exercise> done) {
    for (final type in workoutTypes(done)) {
      final (push, pull, legs) = switch (type) {
        WorkoutType.push => (true, false, false),
        WorkoutType.pull => (false, true, false),
        WorkoutType.legs || WorkoutType.lower => (false, false, true),
        WorkoutType.upper || WorkoutType.chestAndBack => (true, true, false),
        WorkoutType.fullBody => (true, true, true),
        _ => (false, false, false),
      };
      if (push) weekTypes.add(_Count.chest);
      if (pull) weekTypes.add(_Count.back);
      if (legs) weekTypes.add(_Count.legs);
      if (type == WorkoutType.legs || type == WorkoutType.lower) {
        add(_Count.legDays);
      }
    }
    most(_Count.pushPullLegs, weekTypes.length);
  }

  /// The first time an exercise is done isn't a record.
  void _countRecords(_Day day) {
    var records = 0;
    for (final MapEntry(:key, value: best) in day.bests.entries) {
      final climb = climbs[key];
      if (climb == null) {
        climbs[key] = _Climb(best);
        continue;
      }
      if (!isHeavier(best, climb.best)) continue;
      records++;
      climb.best = best;
      final month = day.date.year * 12 + day.date.month;
      if (month != climb.month) {
        climb.months = month == climb.month + 1 ? climb.months + 1 : 1;
        climb.month = month;
        most(_Count.recordMonths, climb.months);
      }
      // For body weight exercises, the weight is only what was added.
      if (climb.first > 0 && !key.bodyweight) {
        most(_Count.stronger, best.weight / climb.first);
      }
    }
    add(_Count.records, records);
    most(_Count.recordsInDay, records);
  }

  void _countBigThree() {
    final three = [
      for (final lift in const [_Count.bench, _Count.squat, _Count.deadlift])
        totals[lift.index],
    ];
    most(_Count.bigThree, three.where((w) => w > 0).length);
    // Two lifts alone don't make a total.
    if (!three.contains(0)) {
      most(_Count.bigThreeTotal, three.reduce((a, b) => a + b));
    }
  }
}

/// Every badge, worked out from the log. They can be lost again only by
/// deleting workouts. [bodyWeights] is what the user weighed and when.
List<WorkoutBadge> badgesFor(Map<DateTime, List<Exercise>> workouts,
    {Map<DateTime, double> bodyWeights = const {}}) {
  final days = workouts.keys.toList()..sort();
  final weighed = bodyWeights.keys.toList()..sort();
  _Counter newCounter() => _Counter(bodyWeights, weighed);
  final ever = newCounter();
  // After which day every badge of a group was earned. Most never are.
  final legendAfter = <BadgeGroup, int>{};
  for (final (i, day) in days.indexed) {
    ever.addDay(day, workouts[day]!);
    for (final group in BadgeGroup.values) {
      if (!legendAfter.containsKey(group) && ever.hasAll(group)) {
        legendAfter[group] = i;
      }
    }
  }

  /// Counts from zero again whenever all badges of [group] are earned.
  (int, _Counter) rounds(BadgeGroup group) {
    final first = legendAfter[group];
    if (first == null) return (0, ever);
    var legends = 1;
    var counter = newCounter();
    for (final day in days.skip(first + 1)) {
      counter.addDay(day, workouts[day]!);
      if (!counter.hasAll(group)) continue;
      legends++;
      counter = newCounter();
    }
    return (legends, counter);
  }

  final badges = <WorkoutBadge>[];
  for (final MapEntry(key: group, value: all) in _badges.entries) {
    final (legends, now) = rounds(group);
    for (final (count, title, target, task, level) in all) {
      badges.add(WorkoutBadge._(group, count, title, target, task, level,
          ever.totals[count.index], legends, now.totals[count.index]));
    }
  }
  return badges;
}

/// The one that is closest, or null if all are earned.
WorkoutBadge? nextBadge(List<WorkoutBadge> badges) {
  final left = badges.where((b) => !b.isEarned);
  return left.isEmpty
      ? null
      : left.reduce((a, b) => b.progress > a.progress ? b : a);
}

/// The colors a trophy goes through, from the most common to the rarest.
enum TrophyColor {
  gray('Gray'),
  bronze('Bronze'),
  emerald('Emerald'),
  silver('Silver'),
  gold('Gold'),
  sapphire('Sapphire'),
  ruby('Ruby'),
  platinum('Platinum'),
  diamond('Diamond'),
  legend('Legend');

  const TrophyColor(this.label);

  final String label;

  /// How many badges it takes in a group that has [all]: one for the first
  /// color, every badge for the last.
  int badgesNeeded(int all) =>
      1 + ((all - 1) * index / (values.length - 1)).round();
}

/// The trophy of a group. It changes color as its badges are earned.
class Trophy {
  Trophy(this.group, this.badges)
      : earned = badges.where((b) => b.isEarned).length;

  final BadgeGroup group;
  final List<WorkoutBadge> badges;
  final int earned;

  /// How often it became a [TrophyColor.legend]. Every time after the first one
  /// is worth a crown.
  int get legends => badges.first.legends;
  int get crowns => math.max(0, legends - 1);

  /// How many badges were earned again since the last time.
  int get earnedAgain => badges.where((b) => b.isEarnedAgain).length;

  int needed(TrophyColor color) => color.badgesNeeded(badges.length);
  bool has(TrophyColor color) => earned >= needed(color);

  /// Null until the first badge is earned.
  TrophyColor? get color => TrophyColor.values.where(has).lastOrNull;

  /// Null once it has the last color.
  TrophyColor? get next =>
      TrophyColor.values.where((c) => !has(c)).firstOrNull;
}

/// One trophy for each group.
List<Trophy> trophiesFor(List<WorkoutBadge> badges) => [
      for (final group in BadgeGroup.values)
        Trophy(group, [for (final b in badges) if (b.group == group) b]),
    ];

/// 4 is "IV". From 4,000 on, it only gets more Ms.
String romanNumeral(int number) {
  const parts = [
    (1000, 'M'), (900, 'CM'), (500, 'D'), (400, 'CD'), (100, 'C'), (90, 'XC'),
    (50, 'L'), (40, 'XL'), (10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I'),
  ];
  final text = StringBuffer();
  for (final (value, letters) in parts) {
    text.write(letters * (number ~/ value));
    number %= value;
  }
  return '$text';
}
