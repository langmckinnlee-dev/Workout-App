/// The muscle groups shown on the body diagram.
enum MuscleGroup {
  chest('Chest'),
  shoulders('Shoulders'),
  traps('Traps'),
  biceps('Biceps'),
  triceps('Triceps'),
  forearms('Forearms'),
  abs('Abs'),
  back('Lats / upper back'),
  lowerBack('Lower back'),
  glutes('Glutes'),
  quads('Quads'),
  hamstrings('Hamstrings'),
  calves('Calves');

  const MuscleGroup(this.label);

  final String label;
}
