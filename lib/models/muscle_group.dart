/// The areas of the body that muscles are grouped under.
enum BodyRegion {
  chest('Chest'),
  back('Back'),
  shoulders('Shoulders'),
  arms('Arms'),
  core('Core'),
  legs('Legs');

  const BodyRegion(this.label);

  final String label;

  Iterable<MuscleGroup> get muscles =>
      MuscleGroup.values.where((m) => m.region == this);
}

/// The muscles the app tracks and shows on the body map.
///
/// Workouts save these by name, so renaming one loses it from past workouts.
/// `chest`, `shoulders` and `back` were used by older versions of the app:
/// don't use them for something else (see saved_muscles.dart).
enum MuscleGroup {
  upperChest(
    'Upper chest',
    BodyRegion.chest,
    job: 'The top of your chest, just under the collarbone. It lifts your '
        'arms up in front of you.',
    tip: 'Press or fly on a bench set to a low incline, around 30 degrees.',
    large: true,
  ),
  lowerChest(
    'Mid / lower chest',
    BodyRegion.chest,
    job: 'The main part of your chest. It pushes things away from you and '
        'pulls your arms together in front of you.',
    tip: 'Flat presses, dips and flies. Lower the weight until you feel a '
        'stretch across your chest.',
    large: true,
  ),
  traps(
    'Traps',
    BodyRegion.back,
    job: 'Runs from your neck down to the middle of your back. It lifts your '
        'shoulders and holds them steady.',
    tip: 'Shrugs with a short pause at the top. Deadlifts help too.',
  ),
  upperBack(
    'Upper back',
    BodyRegion.back,
    job: 'The muscles around your shoulder blades. They pull your shoulders '
        'back.',
    tip: 'Row with your elbows a little away from your sides, and squeeze '
        'your shoulder blades together at the end of each rep.',
    large: true,
  ),
  lats(
    'Lats',
    BodyRegion.back,
    job: 'The big muscles down the sides of your back. They pull your arms '
        'down and back, and make your back look wide.',
    tip: 'Pull-ups, pulldowns and rows. Think about driving your elbows down '
        'towards your hips.',
    large: true,
  ),
  lowerBack(
    'Lower back',
    BodyRegion.back,
    job: 'The muscles along your lower spine. They keep your back straight '
        'when you bend and lift.',
    tip: 'Deadlifts and back extensions. Add weight slowly.',
    large: true,
  ),
  frontDelts(
    'Front delts',
    BodyRegion.shoulders,
    job: 'The front of your shoulders. It lifts your arms in front of you and '
        'helps with every press.',
    tip: 'Overhead presses work it most. Chest presses already train it, so '
        'you may not need anything extra.',
  ),
  sideDelts(
    'Side delts',
    BodyRegion.shoulders,
    job: 'The outside of your shoulders. It lifts your arms out to the sides '
        'and makes your shoulders look wider.',
    tip: 'Presses only help a little, so add lateral raises. Lead with your '
        'elbows and stop around shoulder height.',
  ),
  rearDelts(
    'Rear delts',
    BodyRegion.shoulders,
    job: 'The back of your shoulders. It pulls your arms back.',
    tip: 'Easy to forget. Add face pulls or rear delt flies, with a weight '
        'you can control.',
  ),
  biceps(
    'Biceps',
    BodyRegion.arms,
    job: 'The front of your upper arm. It bends your elbow and turns your '
        'palm up.',
    tip: 'Curl with your palms up and lower the weight slowly. Rows and '
        'pull-ups help too.',
  ),
  triceps(
    'Triceps',
    BodyRegion.arms,
    job: 'The back of your upper arm. It straightens your elbow and helps '
        'with every press.',
    tip: 'Pair a pushdown with an overhead extension, which stretches the '
        'muscle more.',
  ),
  forearms(
    'Forearms',
    BodyRegion.arms,
    job: 'The muscles between your elbow and wrist. They close your grip and '
        'move your wrists.',
    tip: 'Wrist curls, reverse curls and heavy holds.',
  ),
  abs(
    'Abs',
    BodyRegion.core,
    job: 'The front of your stomach. It bends you forward and keeps you '
        'steady when you lift.',
    tip: 'Bring your ribs and hips towards each other on crunches and leg '
        'raises. Add weight once 15 reps feels easy.',
  ),
  obliques(
    'Obliques',
    BodyRegion.core,
    job: 'The sides of your waist. They twist you, bend you sideways and stop '
        'you tipping over.',
    tip: 'Side planks, wood chops and twists. Turn from your ribs, not just '
        'your arms.',
  ),
  glutes(
    'Glutes',
    BodyRegion.legs,
    job: 'Your backside. It straightens your hips when you stand up, climb '
        'or jump.',
    tip: 'Hip thrusts, squats and lunges. Squeeze at the top without arching '
        'your lower back.',
    large: true,
  ),
  abductors(
    'Outer hips',
    BodyRegion.legs,
    job: 'The sides of your hips. They move your legs apart and keep your '
        'hips level when you stand on one leg.',
    tip: 'Hip abductions, or anything you do on one leg.',
  ),
  adductors(
    'Inner thighs',
    BodyRegion.legs,
    job: 'They pull your legs together and help you stand up out of a deep '
        'squat.',
    tip: 'Hip adductions, sumo deadlifts and deep squats.',
  ),
  quads(
    'Quads',
    BodyRegion.legs,
    job: 'The front of your thighs. They straighten your knees.',
    tip: 'Go as deep as you comfortably can on squats and leg presses, then '
        'finish with leg extensions.',
    large: true,
  ),
  hamstrings(
    'Hamstrings',
    BodyRegion.legs,
    job: 'The back of your thighs. They bend your knees and help straighten '
        'your hips.',
    tip: 'Do both kinds: a leg curl, and a hip hinge like a Romanian '
        'deadlift.',
    large: true,
  ),
  calves(
    'Calves',
    BodyRegion.legs,
    job: 'The back of your lower legs. They push you up onto your toes.',
    tip: 'Calf raises with a pause at the bottom and the top. Do some '
        'standing and some seated.',
  );

  const MuscleGroup(
    this.label,
    this.region, {
    required this.job,
    required this.tip,
    this.large = false,
  });

  final String label;
  final BodyRegion region;

  /// Where the muscle is and what it does.
  final String job;

  /// How to train it.
  final String tip;

  /// Big muscles take longer to recover.
  final bool large;
}
