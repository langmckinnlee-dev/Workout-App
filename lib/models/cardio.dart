import 'workout.dart';

/// Matches any of [words] in a name from [simpleName], also as a plural.
RegExp wordPattern(List<String> words) =>
    RegExp(r'\b(?:' + words.map(RegExp.escape).join('|') + r')(?:s|es)?\b');

/// "Pull-Up (Wide)" -> "pull up wide"
String simpleName(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

final _cardio = wordPattern([
  'cardio', 'hiit', 'treadmill', 'run', 'running', 'jog', 'jogging', 'sprint',
  'bike', 'biking', 'cycling', 'elliptical', 'stairmaster', 'stair master',
  'stair climber', 'stair', 'rowing', 'rower', 'jump rope', 'swim', 'swimming',
  'hike', 'hiking', 'incline walk', 'treadmill walk', 'walking', 'walk',
]);

/// Walks that are strength exercises.
final _notCardio = wordPattern(['lunge', 'farmer', 'band', 'monster']);

/// Whether [e] is cardio. Workouts from before that could be chosen go by their
/// name.
bool isCardio(Exercise e) {
  final chosen = e.cardio;
  if (chosen != null) return chosen;
  final name = simpleName(e.name);
  return _cardio.hasMatch(name) && !_notCardio.hasMatch(name);
}
