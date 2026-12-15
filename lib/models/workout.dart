/// One set: how much weight you lifted and for how many reps.
class SetEntry {
  SetEntry({required this.weight, required this.reps});

  final double weight;
  final int reps;

  Map<String, dynamic> toMap() => {'weight': weight, 'reps': reps};

  factory SetEntry.fromMap(Map<String, dynamic> m) => SetEntry(
        weight: (m['weight'] as num).toDouble(),
        reps: (m['reps'] as num).toInt(),
      );
}

/// One exercise (e.g. Bench Press) and the sets you've logged for it.
class Exercise {
  Exercise(this.name);

  final String name;
  final List<SetEntry> sets = [];

  /// "Volume" = weight x reps, summed over every set.
  double get volume =>
      sets.fold<double>(0, (sum, s) => sum + s.weight * s.reps);

  Map<String, dynamic> toMap() => {
        'name': name,
        'sets': sets.map((s) => s.toMap()).toList(),
      };

  factory Exercise.fromMap(Map<String, dynamic> m) {
    final e = Exercise(m['name'] as String);
    for (final s in (m['sets'] as List? ?? const [])) {
      e.sets.add(SetEntry.fromMap(Map<String, dynamic>.from(s as Map)));
    }
    return e;
  }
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
