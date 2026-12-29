import 'dart:math' as math;

import 'muscle_group.dart';

/// One set. For a unilateral exercise, weight/reps are the LEFT side
/// and rightWeight/rightReps are the RIGHT side.
class SetEntry {
  SetEntry({
    required this.weight,
    required this.reps,
    this.rightWeight,
    this.rightReps,
  });

  final double weight;
  final int reps;
  final double? rightWeight;
  final int? rightReps;

  bool get isUnilateral => rightWeight != null && rightReps != null;

  /// Weight x reps, with both sides added together if unilateral.
  double get volume =>
      weight * reps + (rightWeight ?? 0) * (rightReps ?? 0);

  /// Text for showing a logged set.
  String get label => isUnilateral
      ? 'L: ${formatWeight(weight)} x $reps   '
          'R: ${formatWeight(rightWeight!)} x $rightReps'
      : '${formatWeight(weight)} x $reps';

  Map<String, dynamic> toMap() => {
        'weight': weight,
        'reps': reps,
        if (isUnilateral) 'rightWeight': rightWeight,
        if (isUnilateral) 'rightReps': rightReps,
      };

  factory SetEntry.fromMap(Map<String, dynamic> m) => SetEntry(
        weight: (m['weight'] as num).toDouble(),
        reps: (m['reps'] as num).toInt(),
        rightWeight: (m['rightWeight'] as num?)?.toDouble(),
        rightReps: (m['rightReps'] as num?)?.toInt(),
      );
}

/// One exercise (e.g. Bench Press) and the sets you've logged for it.
class Exercise {
  Exercise(
    this.name, {
    String? id,
    this.primary = const [],
    this.secondary = const [],
    this.toFailure = false,
    this.intensity = 8,
    this.unilateral = false,
  }) : id = id ?? _newId();

  /// Identifies this entry within its day. It stays the same when the day is
  /// reloaded from Firestore, even though the Exercise object is a new one.
  final String id;

  final String name;

  /// Muscles this exercise mainly works.
  /// Empty means none were chosen, so the app guesses from the name instead.
  final List<MuscleGroup> primary;

  /// Muscles that help out (they get a smaller, muscle-specific share).
  final List<MuscleGroup> secondary;

  /// True if you took the sets to failure (couldn't do another rep).
  bool toFailure;

  /// How hard the exercise felt, 1 (easy) to 10 (nothing left in the tank).
  int intensity;

  /// True if each side is logged separately.
  bool unilateral;

  final List<SetEntry> sets = [];

  /// "Volume" = weight x reps, summed over every set (and both sides).
  double get volume => sets.fold<double>(0, (sum, s) => sum + s.volume);

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sets': sets.map((s) => s.toMap()).toList(),
        'primary': primary.map((m) => m.name).toList(),
        'secondary': secondary.map((m) => m.name).toList(),
        'toFailure': toFailure,
        'intensity': intensity,
        'unilateral': unilateral,
      };

  /// [index] is the exercise's position in its day. Workouts saved before
  /// exercises had ids use it as their id until the day is next saved.
  factory Exercise.fromMap(Map<String, dynamic> m, {int index = 0}) {
    final e = Exercise(
      m['name'] as String,
      id: m['id'] as String? ?? 'old-$index',
      primary: _parseMuscles(m['primary']),
      secondary: _parseMuscles(m['secondary']),
      toFailure: m['toFailure'] as bool? ?? false,
      intensity: ((m['intensity'] as num?)?.toInt() ?? 8).clamp(1, 10),
      unilateral: m['unilateral'] as bool? ?? false,
    );
    for (final s in (m['sets'] as List? ?? const [])) {
      e.sets.add(SetEntry.fromMap(Map<String, dynamic>.from(s as Map)));
    }
    return e;
  }

  static final _random = math.Random();

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
      '${_random.nextInt(0x7fffffff).toRadixString(36)}';

  /// Turns saved muscle names back into MuscleGroups (unknown names are skipped).
  static List<MuscleGroup> _parseMuscles(Object? raw) => [
        for (final name in (raw as List? ?? const []))
          for (final m in MuscleGroup.values)
            if (m.name == name) m,
      ];
}

String formatWeight(double w) =>
    w % 1 == 0 ? w.toStringAsFixed(0) : w.toString();

/// Strips the time so the same calendar day always gives the same map key.
DateTime dayKey(DateTime d) => DateTime(d.year, d.month, d.day);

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
