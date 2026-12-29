import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/muscle.dart';
import '../models/recovery.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'body_map.dart';
import 'muscle_sheet.dart';
import 'ui.dart';

/// How far back the body map looks. [days] is null for everything.
enum _Period {
  today('Today', 1, 'today'),
  week('7 days', 7, 'in the last 7 days'),
  month('30 days', 30, 'in the last 30 days'),
  all('All time', null, 'since your first workout');

  const _Period(this.label, this.days, this.phrase);

  final String label;
  final int? days;
  final String phrase;
}

/// Muscles that usually get enough work from other exercises, so the app
/// doesn't suggest training them more.
const _trainedAlong = {
  MuscleGroup.frontDelts,
  MuscleGroup.traps,
  MuscleGroup.lowerBack,
  MuscleGroup.forearms,
  MuscleGroup.abductors,
  MuscleGroup.adductors,
};

/// Shows which muscles were trained, or how rested they are, on a body map and
/// in a list. Tap a muscle to read more about it.
class MusclePanel extends StatefulWidget {
  const MusclePanel({super.key, required this.workouts, required this.today});

  final Map<DateTime, List<Exercise>> workouts;
  final DateTime today;

  @override
  State<MusclePanel> createState() => _MusclePanelState();
}

class _MusclePanelState extends State<MusclePanel> {
  static const _shortList = 5;

  _Period _period = _Period.week;
  bool _recovery = false;
  bool _showAll = false;
  MuscleGroup? _open; // the muscle whose details are showing

  DateTime get _today => dayKey(widget.today);

  /// The days with workouts in the last [days] days, ending [ago] days ago.
  Iterable<List<Exercise>> _daysIn(int days, {int ago = 0}) => [
        for (final MapEntry(key: day, value: exercises)
            in widget.workouts.entries)
          if (daysBetween(day, _today) - ago case final d
              when d >= 0 && d < days)
            exercises,
      ];

  MuscleStats _statsFor(_Period period) {
    final past = [
      for (final MapEntry(key: day, value: exercises)
          in widget.workouts.entries)
        if (exercises.isNotEmpty) daysBetween(day, _today),
    ];
    final sinceFirst = past.fold(0, math.max) + 1;
    // Averaged per week, without counting time from before the first workout.
    final days = math.min(period.days ?? sinceFirst, sinceFirst);
    return computeMuscleStats(
      _daysIn(days).expand((e) => e),
      history: widget.workouts.values.expand((e) => e),
      weeks: math.max(1, days / 7),
      full: period == _Period.today ? kFullSetsDay : kFullSetsWeek,
    );
  }

  Future<void> _openMuscle(MuscleGroup muscle) async {
    // Recovery is about right now, so it goes with the last 7 days.
    final period = _recovery ? _Period.week : _period;
    final stats = _statsFor(period);
    setState(() => _open = muscle);
    await showMuscleSheet(
      context,
      MuscleDetails(
        muscle: muscle,
        stats: stats,
        isWeekly: period != _Period.today,
        periodPhrase: period.phrase,
        exercises: exercisesWorking(
          muscle,
          _daysIn(period.days ?? 1 << 30).expand((e) => e),
        ),
        recovery: computeRecovery(widget.workouts, _today)[muscle]!,
        daysSinceTrained: switch (
            lastTrained(widget.workouts, _today)[muscle]) {
          null => null,
          final day => daysBetween(day, _today),
        },
        lastWeeks: [
          for (var ago = 5; ago >= 0; ago--)
            computeMuscleStats(_daysIn(7, ago: ago * 7).expand((e) => e))
                .setsPerWeek(muscle),
        ],
      ),
    );
    if (mounted) setState(() => _open = null);
  }

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Your muscles', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: false,
                    icon: Icon(Icons.local_fire_department),
                    label: Text('Training')),
                ButtonSegment(
                    value: true,
                    icon: Icon(Icons.bedtime),
                    label: Text('Recovery')),
              ],
              selected: {_recovery},
              onSelectionChanged: (s) => setState(() {
                _recovery = s.first;
                _showAll = false;
              }),
            ),
            const SizedBox(height: 12),
            ..._recovery ? _recoveryView() : _trainingView(),
          ],
        ),
      );

  // ---- training ------------------------------------------------------------

  List<Widget> _trainingView() {
    final stats = _statsFor(_period);
    final weekly = _period != _Period.today;
    final worked = [
      for (final m in MuscleGroup.values)
        if (stats.isWorked(m)) m,
    ]..sort((a, b) {
        final sets = stats.setsPerWeek(b).compareTo(stats.setsPerWeek(a));
        return sets != 0
            ? sets
            : stats.intensity(b).compareTo(stats.intensity(a));
      });
    final low = [
      for (final m in MuscleGroup.values)
        if (!_trainedAlong.contains(m) && stats.setsPerWeek(m) < kLowSets) m,
    ]..sort((a, b) => stats.setsPerWeek(a).compareTo(stats.setsPerWeek(b)));

    return [
      Row(
        children: [
          for (final p in _Period.values)
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: p == _period ? Colors.white : kMuted,
                  backgroundColor: p == _period ? kSurfaceHigh : null,
                ),
                onPressed: () => setState(() => _period = p),
                child: Text(p.label, maxLines: 1),
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      BodyMap(
        describe: (side) {
          final names = [
            for (final m in worked)
              if (side.contains(m)) m.label,
          ];
          return names.isEmpty
              ? 'Nothing worked here ${_period.phrase}.'
              : 'Worked ${_period.phrase}, most first: ${names.join(', ')}.';
        },
        colorOf: (m) =>
            stats.isWorked(m) ? kHeat.at(stats.intensity(m)) : null,
        glows: (m) => stats.intensity(m) >= 0.5,
        selected: _open,
        onTap: _openMuscle,
      ),
      const SizedBox(height: 14),
      RampLegend(kHeat, ticks: [
        for (final at in [0.0, 0.25, 0.5])
          (at, formatSets(stats.full * at)),
        (1, '${formatSets(stats.full)}+'),
      ]),
      Text(
        weekly ? 'Hard sets a week' : 'Hard sets today',
        textAlign: TextAlign.center,
        style: const TextStyle(color: kMuted, fontSize: 13),
      ),
      const SizedBox(height: 14),
      if (worked.isEmpty)
        const Text(
          'No sets logged in this period yet. Log a workout and the muscles '
          'you trained will light up.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kMuted),
        )
      else ...[
        if (weekly && low.isNotEmpty) ...[
          _callout(
            icon: Icons.tips_and_updates,
            color: kOrange,
            title: 'Could use more work',
            text: 'Under ${formatSets(kLowSets)} sets a week',
            chips: [
              for (final m in low.take(4))
                (m, '${m.label} · ${formatSets(stats.setsPerWeek(m))}'),
            ],
          ),
          const SizedBox(height: 14),
        ],
        _heading(weekly ? 'Sets a week' : 'Sets today'),
        if (_showAll)
          for (final region in BodyRegion.values) ...[
            _regionLabel(region),
            for (final m in region.muscles) _trainingRow(m, stats, weekly),
          ]
        else
          for (final m in worked.take(_shortList))
            _trainingRow(m, stats, weekly),
        _showAllButton(),
        const Text(
          'A set counts as 1 for the main muscles and ½ for the ones that '
          'help. Light or easy sets add less color.',
          textAlign: TextAlign.center,
          style: TextStyle(color: kMuted, fontSize: 13),
        ),
      ],
      if (stats.unmapped.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          'Not counted (muscle unknown): ${stats.unmapped.join(', ')}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: kMuted, fontSize: 13),
        ),
      ],
    ];
  }

  Widget _trainingRow(MuscleGroup m, MuscleStats stats, bool weekly) {
    final sets = stats.setsPerWeek(m);
    return _row(
      m,
      value: sets / stats.full,
      color: kHeat.at(stats.intensity(m)),
      trailing: weekly
          ? '${formatSets(sets)} · ${setsStatus(sets)}'
          : formatSets(sets),
    );
  }

  // ---- recovery ------------------------------------------------------------

  List<Widget> _recoveryView() {
    final recovery = computeRecovery(widget.workouts, _today);
    final last = lastTrained(widget.workouts, _today);
    final resting = [
      for (final m in MuscleGroup.values)
        if (!recovery[m]!.isReady) m,
    ]..sort((a, b) => recovery[a]!.rested.compareTo(recovery[b]!.rested));

    // Rested muscles that have waited longest, starting with never trained.
    int waited(MuscleGroup m) =>
        last[m] == null ? 1 << 30 : daysBetween(last[m]!, _today);
    final waiting = [
      for (final m in MuscleGroup.values)
        if (recovery[m]!.isReady && !_trainedAlong.contains(m)) m,
    ]..sort((a, b) => waited(b).compareTo(waited(a)));

    return [
      const SizedBox(height: 4),
      BodyMap(
        describe: (side) {
          final names = [
            for (final m in resting)
              if (side.contains(m)) m.label,
          ];
          return names.isEmpty
              ? 'Everything here is rested.'
              : 'Still recovering, most tired first: ${names.join(', ')}.';
        },
        colorOf: (m) => kRest.at(recovery[m]!.rested),
        selected: _open,
        onTap: _openMuscle,
      ),
      const SizedBox(height: 14),
      const RampLegend(kRest, ticks: [(0, 'Tired'), (1, 'Rested')]),
      const SizedBox(height: 14),
      if (waiting.isNotEmpty) ...[
        _callout(
          icon: Icons.bolt,
          color: kGreen,
          title: 'Good to train next',
          text: 'Rested, and waiting the longest',
          chips: [
            for (final m in waiting.take(4))
              (m, '${m.label} · ${daysAgo(last[m] == null ? null : waited(m))}'),
          ],
        ),
        const SizedBox(height: 14),
      ],
      if (_showAll)
        for (final region in BodyRegion.values) ...[
          _regionLabel(region),
          for (final m in region.muscles) _recoveryRow(m, recovery[m]!),
        ]
      else if (resting.isEmpty)
        const Text('Everything is rested and ready to train.',
            textAlign: TextAlign.center)
      else ...[
        _heading('Still recovering'),
        for (final m in resting.take(_shortList))
          _recoveryRow(m, recovery[m]!),
      ],
      _showAllButton(),
      const Text(
        'An estimate from how many hard sets you did and how long ago. How '
        'you feel comes first.',
        textAlign: TextAlign.center,
        style: TextStyle(color: kMuted, fontSize: 13),
      ),
    ];
  }

  Widget _recoveryRow(MuscleGroup m, Recovery recovery) => _row(
        m,
        value: recovery.rested,
        color: kRest.at(recovery.rested),
        trailing: readyText(recovery),
      );

  // ---- shared pieces -------------------------------------------------------

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _regionLabel(BodyRegion region) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 2),
        child: Text(region.label,
            style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700)),
      );

  Widget _showAllButton() => TextButton(
        onPressed: () => setState(() => _showAll = !_showAll),
        child: Text(_showAll
            ? 'Show less'
            : 'Show all ${MuscleGroup.values.length} muscles'),
      );

  /// A muscle's name and numbers over a bar.
  Widget _row(
    MuscleGroup m, {
    required double value,
    required Color color,
    required String trailing,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openMuscle(m),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(m.label,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  Text(trailing,
                      style: const TextStyle(color: kMuted, fontSize: 14)),
                  const Icon(Icons.chevron_right, size: 18, color: kMuted),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: value.clamp(0, 1),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: color,
                backgroundColor: kSurfaceHigh,
              ),
            ],
          ),
        ),
      );

  /// A tip with a few muscles to tap.
  Widget _callout({
    required IconData icon,
    required Color color,
    required String title,
    required String text,
    required List<(MuscleGroup, String)> chips,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kSurfaceHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      Text(text,
                          style: const TextStyle(color: kMuted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (m, label) in chips)
                  ActionChip(
                    label: Text(label),
                    backgroundColor: kLine,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () => _openMuscle(m),
                  ),
              ],
            ),
          ],
        ),
      );
}
