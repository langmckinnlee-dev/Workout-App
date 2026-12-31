import 'dart:math' as math;

import 'distance.dart';
import 'equipment.dart';
import 'muscle_group.dart';
import 'saved_muscles.dart';

export 'distance.dart';
export 'equipment.dart';

/// How a set ended.
enum SetOutcome {
  completed('Done'),

  /// Every logged rep went up, but there wasn't another one left.
  toFailure('To failure'),

  /// The weight didn't go up, e.g. a missed PR. Reps are the ones finished
  /// before the miss, often 0.
  missed('Failed attempt');

  const SetOutcome(this.label);

  final String label;
}

/// One set. For a unilateral exercise, weight/reps are the LEFT side
/// and rightWeight/rightReps are the RIGHT side.
///
/// A hold (see [Exercise.hold]) has [holdSeconds] and 0 reps, so it adds
/// nothing to anything that counts reps or weight x reps.
class SetEntry {
  SetEntry({
    required this.weight,
    required this.reps,
    this.rightWeight,
    this.rightReps,
    this.holdSeconds,
    this.rightHoldSeconds,
    this.outcome = SetOutcome.completed,
    this.bodyWeight,
    this.setSeconds,
    this.restSeconds,
    this.meters,
  });

  double weight;
  int reps;
  double? rightWeight;
  int? rightReps;

  /// How long it was held, or null if it wasn't a hold.
  int? holdSeconds;
  int? rightHoldSeconds;
  SetOutcome outcome;

  /// What you weighed when you did this set, if it was a bodyweight exercise.
  /// [weight] is then only the weight added on top.
  final double? bodyWeight;

  /// How long the set took, if it was timed.
  final int? setSeconds;

  /// How long you rested before this set, if it was timed.
  final int? restSeconds;

  /// How far you went, for cardio. If there were pauses, the last stretch has
  /// the distance of all of them (see CardioBout).
  double? meters;

  /// A stretch of cardio, and the pause before it.
  SetEntry.time(int seconds, {int? pause, double? meters})
      : this(
          weight: 0,
          reps: 0,
          setSeconds: seconds,
          restSeconds: pause,
          meters: meters,
        );

  bool get isHold => holdSeconds != null;

  /// What was done with the weight: reps, or seconds for a hold.
  int get amount => holdSeconds ?? reps;
  int? get rightAmount =>
      !isUnilateral ? null : (isHold ? rightHoldSeconds ?? 0 : rightReps);

  /// Seconds held, with both sides added together if unilateral.
  int get heldSeconds => (holdSeconds ?? 0) + (rightHoldSeconds ?? 0);

  /// Changes the numbers. The amounts are seconds if this is a hold.
  void change(double weight, int amount, double? rightWeight, int? rightAmount) {
    this.weight = weight;
    this.rightWeight = rightWeight;
    if (isHold) {
      holdSeconds = amount;
      rightHoldSeconds = rightAmount;
    } else {
      reps = amount;
      rightReps = rightAmount;
    }
  }

  /// Everything lifted per rep (on the left side if unilateral).
  double get totalLoad => weight + (bodyWeight ?? 0);

  bool get isUnilateral => rightWeight != null && rightReps != null;

  /// False for an attempt where not even one rep was finished, or that couldn't
  /// be held at all.
  bool get hasWork => amount > 0 || (rightAmount ?? 0) > 0;

  /// Load x reps, with both sides added together if unilateral.
  double get volume =>
      totalLoad * reps +
      ((rightWeight ?? 0) + (bodyWeight ?? 0)) * (rightReps ?? 0);

  Map<String, dynamic> toMap() => {
        'weight': weight,
        'reps': reps,
        if (isUnilateral) 'rightWeight': rightWeight,
        if (isUnilateral) 'rightReps': rightReps,
        'hold': ?holdSeconds,
        'rightHold': ?rightHoldSeconds,
        if (outcome != SetOutcome.completed) 'outcome': outcome.name,
        if (bodyWeight != null) 'bodyWeight': bodyWeight,
        if (setSeconds != null) 'setSeconds': setSeconds,
        if (restSeconds != null) 'restSeconds': restSeconds,
        if (meters != null) 'meters': meters,
      };

  /// [fallback] is used when the set has no outcome of its own.
  factory SetEntry.fromMap(
    Map<String, dynamic> m, {
    SetOutcome fallback = SetOutcome.completed,
  }) =>
      SetEntry(
        weight: (m['weight'] as num).toDouble(),
        reps: (m['reps'] as num).toInt(),
        rightWeight: (m['rightWeight'] as num?)?.toDouble(),
        rightReps: (m['rightReps'] as num?)?.toInt(),
        holdSeconds: (m['hold'] as num?)?.toInt(),
        rightHoldSeconds: (m['rightHold'] as num?)?.toInt(),
        outcome: SetOutcome.values.asNameMap()[m['outcome']] ?? fallback,
        bodyWeight: (m['bodyWeight'] as num?)?.toDouble(),
        setSeconds: (m['setSeconds'] as num?)?.toInt(),
        restSeconds: (m['restSeconds'] as num?)?.toInt(),
        meters: (m['meters'] as num?)?.toDouble(),
      );
}

/// One exercise (e.g. Bench Press) and the sets you've logged for it.
class Exercise {
  Exercise(
    this.name, {
    String? id,
    this.primary = const [],
    this.secondary = const [],
    this.intensity = 8,
    this.unilateral = false,
    this.bodyweight = false,
    this.hold = false,
    this.cardio,
    this.equipment,
    this.customEquipment,
    this.distanceUnit,
    this.note,
  }) : id = id ?? _newId();

  /// Identifies this entry within its day. It stays the same when the day is
  /// reloaded from Firestore, even though the Exercise object is a new one.
  final String id;

  final String name;

  /// The same for the same exercise, however it was typed.
  late final String key = name.trim().toLowerCase();

  /// Muscles this exercise mainly works.
  /// Empty means none were chosen, so the app guesses from the name instead.
  final List<MuscleGroup> primary;

  /// Muscles that help out (each set counts as half a set for them).
  final List<MuscleGroup> secondary;

  /// How hard the exercise felt, 1 (easy) to 10 (nothing left in the tank).
  int intensity;

  /// True if each side is logged separately.
  bool unilateral;

  /// True if you lift your own body, e.g. pull-ups. Sets then only need the
  /// weight you added, if any.
  bool bodyweight;

  /// True for an isometric exercise, e.g. a plank: you hold still, and each set
  /// has a time instead of reps.
  bool hold;

  /// True for cardio, which is logged by time instead of sets (see
  /// [SetEntry.time]). Null for workouts from before this could be chosen.
  final bool? cardio;

  bool get isTimed => cardio ?? false;

  /// What it was done with, or null if not chosen.
  Equipment? equipment;

  /// The name the user typed, if [equipment] is [Equipment.other].
  String? customEquipment;

  /// The unit chosen for the distance, or null for the usual one.
  DistanceUnit? distanceUnit;

  /// Something to remember, e.g. "Seat on 4". Only the user sees it.
  String? note;

  /// What to show for the equipment, or null if none was chosen.
  String? get equipmentName => equipment == Equipment.other
      ? customEquipment ?? equipment!.label
      : equipment?.label;

  /// For checking whether two exercises used the same equipment.
  String? get equipmentKey => equipmentName?.toLowerCase();

  final List<SetEntry> sets = [];

  /// A weight as shown in a set, e.g. "135 lb", or "BW + 45 lb" for bodyweight
  /// exercises.
  String loadText(double weight) {
    final lb = '${formatWeight(weight)} lb';
    if (!bodyweight) return lb;
    return weight == 0 ? 'BW' : 'BW + $lb';
  }

  /// Reps as a number, or the seconds of a hold as a time.
  String amountText(int amount) => hold ? formatSeconds(amount) : '$amount';

  /// Goes between a weight and an [amountText].
  String get times => hold ? ' for ' : ' × ';

  /// E.g. "135 lb × 8", or "BW for 1:30" for a hold.
  String setText(double weight, int amount) =>
      '${loadText(weight)}$times${amountText(amount)}';

  /// Seconds of cardio, without the pauses.
  int get seconds =>
      isTimed ? sets.fold(0, (sum, s) => sum + (s.setSeconds ?? 0)) : 0;

  /// How far the cardio went, or 0 if no distance was entered.
  double get meters => sets.fold(0, (sum, s) => sum + (s.meters ?? 0));

  /// True once there is any work logged. Failed attempts don't count.
  bool get isDone => isTimed ? seconds > 0 : sets.any((s) => s.hasWork);

  /// "Volume" = load x reps, summed over every set (and both sides).
  double get volume => sets.fold<double>(0, (sum, s) => sum + s.volume);

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sets': sets.map((s) => s.toMap()).toList(),
        'primary': primary.map((m) => m.name).toList(),
        'secondary': secondary.map((m) => m.name).toList(),
        'intensity': intensity,
        'unilateral': unilateral,
        'bodyweight': bodyweight,
        if (hold) 'hold': true,
        if (cardio != null) 'cardio': cardio,
        if (equipment != null) 'equipment': equipment!.name,
        if (customEquipment != null) 'customEquipment': customEquipment,
        if (distanceUnit != null) 'distanceUnit': distanceUnit!.name,
        'note': ?note,
      };

  /// [index] is the exercise's position in its day. Workouts saved before
  /// exercises had ids use it as their id until the day is next saved.
  factory Exercise.fromMap(Map<String, dynamic> m, {int index = 0}) {
    final name = titleCase(m['name'] as String);
    final muscles = parseSavedMuscles(name, m['primary'], m['secondary']);
    final e = Exercise(
      name,
      id: m['id'] as String? ?? 'old-$index',
      primary: muscles.primary,
      secondary: muscles.secondary,
      intensity: ((m['intensity'] as num?)?.toInt() ?? 8).clamp(1, 10),
      unilateral: m['unilateral'] as bool? ?? false,
      bodyweight: m['bodyweight'] as bool? ?? false,
      hold: m['hold'] as bool? ?? false,
      cardio: m['cardio'] as bool?,
      equipment: Equipment.values.asNameMap()[m['equipment']],
      customEquipment: m['customEquipment'] as String?,
      distanceUnit: DistanceUnit.values.asNameMap()[m['distanceUnit']],
      note: m['note'] as String?,
    );
    // Older workouts marked the whole exercise as taken to failure.
    final fallback = m['toFailure'] == true
        ? SetOutcome.toFailure
        : SetOutcome.completed;
    for (final s in (m['sets'] as List? ?? const [])) {
      e.sets.add(SetEntry.fromMap(
        Map<String, dynamic>.from(s as Map),
        fallback: fallback,
      ));
    }
    return e;
  }

  static final _random = math.Random();

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
      '${_random.nextInt(0x7fffffff).toRadixString(36)}';
}

final _wordStart = RegExp(r'(^|[\s\-(\[/&+"])(\p{Ll})', unicode: true);

/// "cable lateral raise (single-arm)" -> "Cable Lateral Raise (Single-Arm)".
/// The other letters stay as typed, so "RDL" does too.
String titleCase(String name) => name.replaceAllMapped(
    _wordStart, (m) => '${m[1]}${m[2]!.toUpperCase()}');

String formatWeight(double w) =>
    w % 1 == 0 ? w.toStringAsFixed(0) : w.toString();

/// 12345.6 -> "12,346"
String formatNumber(num n) => n.round().toString().replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'), (m) => '${m[0]},');

/// 95 -> "1:35", 3700 -> "1:01:40"
String formatSeconds(int seconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  final minutes = seconds ~/ 60;
  return minutes < 60
      ? '$minutes:${two(seconds % 60)}'
      : '${minutes ~/ 60}:${two(minutes % 60)}:${two(seconds % 60)}';
}

/// 1930 -> "32 min"
String formatMinutes(int seconds) =>
    seconds < 60 ? '$seconds sec' : '${(seconds / 60).round()} min';

/// Seconds of cardio in all of [exercises].
int cardioSeconds(Iterable<Exercise> exercises) =>
    exercises.fold(0, (sum, e) => sum + e.seconds);

/// Seconds of holds in all of [exercises].
int heldSeconds(Iterable<Exercise> exercises) => exercises.fold(
    0, (sum, e) => e.sets.fold(sum, (sum, s) => sum + s.heldSeconds));

/// Sets in all of [exercises]. Cardio doesn't have any.
int countSets(Iterable<Exercise> exercises) =>
    exercises.fold(0, (sum, e) => sum + (e.isTimed ? 0 : e.sets.length));

/// Strips the time so the same calendar day always gives the same map key.
DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar days from [a] to [b]. Rounded, because a day is 23 or 25 hours long
/// when the clocks change.
int daysBetween(DateTime a, DateTime b) =>
    (dayKey(b).difference(dayKey(a)).inHours / 24).round();

/// "2026-12-14" -- used as the Firestore document id for a day.
/// DateTime.parse() turns it back into a date.
String dayId(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String shortDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';
