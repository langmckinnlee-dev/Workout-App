import 'package:material_ui/material_ui.dart';

import '../models/cardio.dart';
import '../models/cardio_effort.dart';
import '../models/exercise_library.dart';
import '../models/muscle.dart';
import '../models/recovery.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'body_map.dart';
import 'ui.dart';

/// 7.5 -> "7.5", 12.0 -> "12"
String formatSets(double sets) =>
    sets.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

/// Sets a week that most people aim for, and the least that does much.
const double kLowSets = 5;
const double kGoalFrom = 10;
const double kGoalTo = 20;

String setsStatus(double setsPerWeek) => switch (setsPerWeek) {
      <= 0 => 'None',
      < kLowSets => 'Low',
      < kGoalFrom => 'Building',
      <= kGoalTo => 'On target',
      _ => 'High',
    };

String daysAgo(int? days) => switch (days) {
      null => 'no sets yet',
      0 => 'today',
      1 => 'yesterday',
      _ => '$days days ago',
    };

String readyText(Recovery recovery) => switch (recovery.daysUntilReady) {
      0 => 'Ready',
      1 => 'Ready in about 1 day',
      final d => 'Ready in about $d days',
    };

/// One exercise that worked a muscle. Cardio has seconds instead of sets, and
/// [cardioSets] is how many sets that counts as. [main] is false if the muscle
/// only helped.
typedef WorkedBy = ({
  String name,
  int sets,
  int seconds,
  double cardioSets,
  bool main,
});

/// The exercises that worked [muscle], most work first.
List<WorkedBy> exercisesWorking(
    MuscleGroup muscle, Iterable<Exercise> exercises) {
  final found = <(String, bool), WorkedBy>{};
  for (final e in exercises) {
    final sets =
        e.isTimed ? 0 : e.sets.where((s) => s.hasWork).length;
    final target = targetOf(e);
    if (!e.isDone || target == null) continue;
    final main = target.primary.contains(muscle);
    if (!main && !target.secondary.contains(muscle)) continue;
    final key = (e.key, main);
    found[key] = (
      name: e.name.trim(),
      sets: sets + (found[key]?.sets ?? 0),
      seconds: e.seconds + (found[key]?.seconds ?? 0),
      cardioSets: (e.isTimed ? cardioSets(e) : 0.0) +
          (found[key]?.cardioSets ?? 0),
      main: main,
    );
  }
  double counted(WorkedBy e) =>
      (e.sets + e.cardioSets) * (e.main ? 1 : kHelpingShare);
  return found.values.toList()
    ..sort((a, b) => counted(b).compareTo(counted(a)));
}

/// Everything shown about one muscle.
class MuscleDetails {
  const MuscleDetails({
    required this.muscle,
    required this.stats,
    required this.isWeekly,
    required this.periodPhrase,
    required this.exercises,
    required this.recovery,
    required this.daysSinceTrained,
    required this.lastWeeks,
  });

  final MuscleGroup muscle;
  final MuscleStats stats;

  /// False when [stats] is for a single day.
  final bool isWeekly;

  /// e.g. "in the last 7 days"
  final String periodPhrase;
  final List<WorkedBy> exercises;
  final Recovery recovery;

  /// Null if it was never trained.
  final int? daysSinceTrained;

  /// Sets in each of the last weeks, oldest first.
  final List<double> lastWeeks;
}

/// Slides up everything there is to know about one muscle.
Future<void> showMuscleSheet(BuildContext context, MuscleDetails details) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _MuscleSheet(details),
    );

class _MuscleSheet extends StatelessWidget {
  const _MuscleSheet(this.d);

  final MuscleDetails d;

  @override
  Widget build(BuildContext context) {
    final m = d.muscle;
    final sets = d.stats.setsPerWeek(m);
    final color = areaColor(m);
    final suggestions = [
      for (final p in kPresetExercises)
        if (p.primary.contains(m) && !p.cardio) p.name,
    ];
    const gap = SizedBox(height: 22);

    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.82),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(m.region.label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          Text(m.label, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(m.job, style: const TextStyle(fontSize: 16, height: 1.4)),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BigStat(
                    formatSets(sets), d.isWeekly ? 'sets a week' : 'sets today'),
              ),
              Expanded(
                child: switch (d.daysSinceTrained) {
                  null => const BigStat('Never', 'trained'),
                  0 => const BigStat('Today', 'last trained'),
                  1 => const BigStat('1 day', 'since trained'),
                  final days => BigStat('$days days', 'since trained'),
                },
              ),
              Expanded(
                child: BigStat(
                  '${(d.recovery.rested * 100).round()}%',
                  d.recovery.isReady ? 'rested, ready' : 'rested',
                ),
              ),
            ],
          ),
          if (d.isWeekly) ...[
            const SizedBox(height: 16),
            _GoalBar(sets: sets, color: kHeat.at(d.stats.intensity(m))),
            const SizedBox(height: 8),
            Text(_advice(sets), style: const TextStyle(color: kMuted)),
          ],
          if (!d.recovery.isReady) ...[
            const SizedBox(height: 8),
            Text('${readyText(d.recovery)}. This is an estimate.',
                style: const TextStyle(color: kMuted)),
          ],
          if (d.lastWeeks.any((s) => s > 0)) ...[
            gap,
            _title(context, 'Last ${d.lastWeeks.length} weeks'),
            const SizedBox(height: 10),
            _WeekSets(d.lastWeeks),
          ],
          if (d.exercises.isNotEmpty) ...[
            gap,
            _title(context, 'What worked it'),
            Text(_capital(d.periodPhrase),
                style: const TextStyle(color: kMuted)),
            const SizedBox(height: 4),
            for (final e in d.exercises)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(e.name,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    Text(
                      '${[
                        if (e.sets > 0) '${e.sets} set${e.sets == 1 ? '' : 's'}',
                        if (e.seconds > 0)
                          '${formatMinutes(e.seconds)} '
                              '(≈ ${_setCount(e.cardioSets)})',
                      ].join(' + ')}'
                      '${e.main ? '' : ', helping'}',
                      style: const TextStyle(color: kMuted),
                    ),
                  ],
                ),
              ),
          ],
          gap,
          _title(context, 'How to train it'),
          const SizedBox(height: 4),
          Text(m.tip, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 6),
          const Text(
            'General information, not medical advice. Stop if something hurts.',
            style: TextStyle(color: kMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final name in suggestions)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: kSurfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(name),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  static Widget _title(BuildContext context, String text) =>
      Text(text, style: Theme.of(context).textTheme.titleMedium);

  static String _advice(double sets) => switch (sets) {
        < kLowSets =>
          'Most people aim for 10 to 20 sets a week. If you are new, even a '
              'few sets make a difference.',
        < kGoalFrom =>
          'A good base. Most people aim for 10 to 20 sets a week.',
        <= kGoalTo => 'Right in the 10 to 20 sets most people aim for.',
        _ => 'More than the 10 to 20 sets most people aim for. Make sure you '
            'are recovering well.',
      };
}

/// Sets a week on a scale from 0 to 25, with the 10 to 20 range marked.
class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.sets, required this.color});

  final double sets;
  final Color color;

  static const _max = 25.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final unit = box.maxWidth / _max;
          Widget label(double at) => Positioned(
                left: at * unit - 15,
                width: 30,
                top: 18,
                child: Text(formatSets(at),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kMuted, fontSize: 12)),
              );
          return SizedBox(
            height: 36,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 14,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Stack(
                      children: [
                        const ColoredBox(
                            color: kSurfaceHigh, child: SizedBox.expand()),
                        Positioned(
                          left: kGoalFrom * unit,
                          width: (kGoalTo - kGoalFrom) * unit,
                          top: 0,
                          bottom: 0,
                          child: const ColoredBox(color: Color(0xFF3B4959)),
                        ),
                        Container(
                          width: sets.clamp(0, _max) * unit,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                label(kGoalFrom),
                label(kGoalTo),
              ],
            ),
          );
        },
      );
}

/// A bar for the sets in each week, oldest first. The last one is this week.
class _WeekSets extends StatelessWidget {
  const _WeekSets(this.weeks);

  final List<double> weeks;

  @override
  Widget build(BuildContext context) {
    final most = weeks.reduce((a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, sets) in weeks.indexed)
          Expanded(
            child: Column(
              children: [
                Text(formatSets(sets),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Container(
                  width: 28,
                  height: sets == 0 ? 3 : 6 + 50 * sets / most,
                  decoration: BoxDecoration(
                    color: sets == 0
                        ? kLine
                        : i == weeks.length - 1
                            ? kBlue
                            : kBlue.withValues(alpha: 0.5),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  i == weeks.length - 1
                      ? 'Now'
                      : '${weeks.length - 1 - i} wk',
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "1 set", "2.5 sets"
/// Where the work of a hold comes from (see [holdSets]).
const holdExplanation =
    'The longer you hold, the more your muscles work. $kHoldSecondsPerSet '
    'seconds count like one hard set of about 10 reps, and 15 seconds like '
    'half of one. After $kHoldSecondsPerSet seconds, extra time still counts, '
    'but less: a minute is 1.2 sets and 3 minutes are 2, the most one hold can '
    'be.\n\n'
    'Weight counts too: half of the heaviest you have held is half the work. '
    'Going to failure adds 15%. This is an estimate.';

String _setCount(double sets) {
  final text = formatSets(sets);
  return '$text ${text == '1' ? 'set' : 'sets'}';
}

/// Explains how hard some cardio was and where that comes from.
String cardioEffortText(Exercise e) {
  final kind = cardioKind(e.name);
  final mets = cardioMets(e);
  final bouts = cardioBouts(e);
  final measured = bouts.where((b) => b.metsBySpeed(kind) != null).length;
  final from = measured > 0 && measured == bouts.length
      ? 'your speed'
      : measured > 0
          ? 'your speed, and your intensity rating where there is no distance'
          : 'your intensity rating of ${e.intensity}';
  final tip = switch (kind) {
    _ when measured == bouts.length && measured > 0 =>
      'Your intensity rating then adjusts the color a little.',
    _ when kind.metsAt(1) != null =>
      'Add a distance to go by your speed instead.',
    _ => 'Speed is not used here, because it does not say how hard '
        'this kind of cardio is.',
  };
  final effort = (mets ?? kind.metsFelt(e.intensity)).toStringAsFixed(1);
  return '${mets == null ? 'This would take' : 'This took'} about $effort '
      'times the energy of sitting still, going by $from. $tip '
      'This is an estimate.';
}

/// Shows which muscles [exercise] works, on the body and in words.
Future<void> showExerciseMuscles(BuildContext context, Exercise exercise) {
  final target = targetOf(exercise);
  final main = target?.primary ?? const <MuscleGroup>[];
  final helping = target?.secondary ?? const <MuscleGroup>[];
  final credit = cardioSets(exercise);
  final (mainCredit, helpingCredit) = !exercise.isTimed
      ? ('1 set each', '½ set each')
      : credit == 0
          ? ('full credit', 'half credit')
          : (
              'like ${_setCount(credit)}',
              'like ${_setCount(credit * kHelpingShare)}'
            );
  final mainColor = kHeat.at(1);
  final helpingColor = kHeat.at(0.5);

  List<Widget> section(String title, Color color, List<MuscleGroup> muscles) =>
      [
        const SizedBox(height: 18),
        Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        for (final m in muscles)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '${m.label}. ',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: m.job, style: const TextStyle(color: kMuted)),
            ])),
          ),
      ];

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (context) => ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.82),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(exercise.name,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          BodyMap(
            describe: (side) {
              String names(List<MuscleGroup> muscles) => [
                    for (final m in muscles)
                      if (side.contains(m)) m.label,
                  ].join(', ');
              final text = [
                if (names(main) case final n when n.isNotEmpty) 'Main: $n.',
                if (names(helping) case final n when n.isNotEmpty)
                  'Helping: $n.',
              ].join(' ');
              return text.isEmpty ? 'Nothing worked here.' : text;
            },
            maxWidth: 300,
            colorOf: (m) => main.contains(m)
                ? mainColor
                : helping.contains(m)
                    ? helpingColor
                    : null,
          ),
          if (main.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                isCardio(exercise)
                    ? 'No muscles are set for this cardio, so it does not '
                        'show on your muscle map.'
                    :
                'The app does not know which muscles this works. You can '
                'choose them when you add an exercise: find it in the Yours '
                'tab and tap Edit.',
              ),
            ),
          if (main.isNotEmpty)
            ...section('Main muscles, $mainCredit', mainColor, main),
          if (helping.isNotEmpty)
            ...section('Helping muscles, $helpingCredit', helpingColor, helping),
          if (exercise.isTimed) ...[
            const SizedBox(height: 22),
            Text('How hard it was',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(cardioEffortText(exercise),
                style: const TextStyle(fontSize: 15, height: 1.4)),
          ],
          if (exercise.hold) ...[
            const SizedBox(height: 22),
            Text('How hard a hold is',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            const Text(holdExplanation,
                style: TextStyle(fontSize: 15, height: 1.4)),
          ],
        ],
      ),
    ),
  );
}
