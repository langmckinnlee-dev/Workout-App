import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/badges.dart';
import '../models/workout.dart';
import '../theme.dart';
import 'shelf.dart';
import 'trophy.dart';
import 'ui.dart';

IconData _icon(BadgeGroup group) => switch (group) {
      BadgeGroup.days => Icons.calendar_month,
      BadgeGroup.weeks => Icons.local_fire_department,
      BadgeGroup.weight => Icons.scale,
      BadgeGroup.plates => Icons.fitness_center,
      BadgeGroup.bigLifts => Icons.emoji_events,
      BadgeGroup.reps => Icons.repeat,
      BadgeGroup.body => Icons.accessibility_new,
      BadgeGroup.cardio => Icons.directions_run,
      BadgeGroup.muscles => Icons.sports_gymnastics,
      BadgeGroup.variety => Icons.explore,
      BadgeGroup.records => Icons.trending_up,
      BadgeGroup.dates => Icons.celebration,
      BadgeGroup.habits => Icons.self_improvement,
    };

/// The trophies and the badge that is next. Tap it to see them all.
class BadgesPanel extends StatelessWidget {
  const BadgesPanel(
      {super.key, required this.workouts, this.bodyWeights = const {}});

  final Map<DateTime, List<Exercise>> workouts;

  /// What the user weighed on which day.
  final Map<DateTime, double> bodyWeights;

  @override
  Widget build(BuildContext context) {
    final badges = badgesFor(workouts, bodyWeights: bodyWeights);
    final trophies = trophiesFor(badges);
    final next = nextBadge(badges);
    return Panel(
      onTap: () => _showSheet(context, _TrophyCase(trophies)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trophies',
                        style: Theme.of(context).textTheme.titleLarge),
                    Text(_earned(badges),
                        style: const TextStyle(
                            color: kOrange, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: kMuted),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) => Shelves(
              _rowsOf([
                for (final t in trophies)
                  (
                    child: TrophyCup(_icon(t.group),
                        color: t.color, crowns: t.crowns, size: 42),
                    label: null,
                    onTap: null,
                  ),
              ], box.maxWidth ~/ 44),
              itemSize: 42,
            ),
          ),
          const SizedBox(height: 16),
          if (next == null)
            const Text('You earned every badge. Incredible!')
          else
            _NextBadge(next),
        ],
      ),
    );
  }
}

/// "4 of 19 badges"
String _earned(List<WorkoutBadge> badges) =>
    '${badges.where((b) => b.isEarned).length} of ${badges.length} badges';

void _showSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: child,
      ),
    );

class _NextBadge extends StatelessWidget {
  const _NextBadge(this.badge);

  final WorkoutBadge badge;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(
          children: [
            BadgeMedal(badge, _icon(badge.group), color: null, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Next: ${badge.title}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  Text(badge.task, style: const TextStyle(color: kMuted)),
                  if (badge.progressText case final progress?)
                    Text(progress,
                        style: const TextStyle(color: kMuted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Splits [items] into rows of at most [most], all about equally long.
List<List<T>> _rowsOf<T>(List<T> items, int most) {
  final rows = (items.length / math.max(1, most)).ceil();
  final length = (items.length / rows).ceil();
  return [
    for (var i = 0; i < items.length; i += length)
      items.sublist(i, math.min(i + length, items.length)),
  ];
}

/// How many tiles fit next to each other. Large text needs more room.
int _columns(BuildContext context, double width) =>
    (width / MediaQuery.textScalerOf(context).scale(150)).floor().clamp(1, 3);

/// Puts tiles next to each other in rows. In a row they are equally high. Each
/// row is made when it comes into view, because all at once takes a moment.
class _Tiles extends StatelessWidget {
  const _Tiles(this.count, this.tile);

  final int count;
  final Widget Function(int i) tile;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, box) {
          final columns = _columns(context, box.crossAxisExtent);
          return SliverList.builder(
            itemCount: (count / columns).ceil(),
            itemBuilder: (context, row) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    for (var i = row * columns; i < (row + 1) * columns; i++)
                      Expanded(child: i < count ? tile(i) : const SizedBox()),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

/// A sheet with a [top], and below it things that are made when they come into
/// view.
class _LongSheet extends StatelessWidget {
  const _LongSheet({required this.top, required this.below});

  final List<Widget> top;
  final Widget below;

  @override
  Widget build(BuildContext context) => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.list(children: top),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            sliver: below,
          ),
        ],
      );
}

/// Every trophy. Tap one to see its colors and badges.
class _TrophyCase extends StatelessWidget {
  const _TrophyCase(this.trophies);

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) => _LongSheet(
        top: [
          Text('Trophies', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text('${_earned([for (final t in trophies) ...t.badges])} earned',
              style: const TextStyle(color: kMuted)),
          const SizedBox(height: 16),
        ],
        below: SliverLayoutBuilder(
          builder: (context, box) {
            final shelves = Shelves(
              _rowsOf([
                for (final t in trophies)
                  (
                    child: TrophyCup(_icon(t.group),
                        color: t.color, crowns: t.crowns, size: 104),
                    label: _TrophyLabel(t),
                    onTap: () => _showSheet(context, _TrophyDetails(t)),
                  ),
              ], _columns(context, box.crossAxisExtent)),
              itemSize: 104,
            );
            return SliverList.builder(
              itemCount: shelves.rows.length,
              itemBuilder: (context, i) => shelves.shelf(i),
            );
          },
        ),
      );
}

class _TrophyLabel extends StatelessWidget {
  const _TrophyLabel(this.trophy);

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final color = trophy.color;
    return Column(
      children: [
        Text(trophy.group.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        Text(_colorName(trophy) ?? 'Not earned yet',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: color == null
                    ? _onWood
                    : Color.lerp(trophyShades(color).main, Colors.white, 0.5),
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: _ColorBar(trophy),
        ),
        const SizedBox(height: 8),
        Text(_toNext(trophy),
            textAlign: TextAlign.center,
            style: const TextStyle(color: _onWood, fontSize: 13)),
      ],
    );
  }
}

/// Less important text on the front of a shelf.
const _onWood = Color(0xFFD9C6B8);

/// "Emerald" or "Legend · Crown II", or null if it isn't earned yet.
String? _colorName(Trophy trophy) => trophy.crowns > 0
    ? '${trophy.color?.label} · Crown ${romanNumeral(trophy.crowns)}'
    : trophy.color?.label;

/// "Crown II", the one that comes next.
String _nextCrown(int legends) => 'Crown ${romanNumeral(legends)}';

/// "2 more badges for Emerald"
String _toNext(Trophy trophy) {
  final next = trophy.next;
  if (next == null) {
    return '${trophy.earnedAgain} of ${trophy.badges.length} badges for '
        '${_nextCrown(trophy.legends)}';
  }
  final left = trophy.needed(next) - trophy.earned;
  return '$left more ${left == 1 ? 'badge' : 'badges'} for ${next.label}';
}

/// Ten small pieces, colored in as far as the trophy got.
class _ColorBar extends StatelessWidget {
  const _ColorBar(this.trophy);

  final Trophy trophy;

  @override
  Widget build(BuildContext context) => Row(
        spacing: 3,
        children: [
          for (final color in TrophyColor.values)
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color:
                      trophy.has(color)
                      ? trophyShades(color).main
                      : Colors.black38,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      );
}

/// One trophy, all the colors it can have, and its badges as medals.
class _TrophyDetails extends StatelessWidget {
  const _TrophyDetails(this.trophy);

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final color = trophy.color;
    final group = trophy.group;
    final titles = Theme.of(context).textTheme;
    return _LongSheet(
      top: [
        Shelves(
          [
            [
              (
                child: TrophyCup(_icon(group),
                    color: color, crowns: trophy.crowns, size: 168),
                label: null,
                onTap: null,
              ),
            ],
          ],
          itemSize: 168,
        ),
        const SizedBox(height: 14),
        Text(group.title,
            textAlign: TextAlign.center, style: titles.headlineMedium),
        if (color != null)
          Text(
              trophy.crowns > 0
                  ? _colorName(trophy)!
                  : '${color.label} trophy',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: asText(trophyShades(color).main),
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(_toNext(trophy),
            textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 14,
          children: [
            for (final c in TrophyColor.values) _ColorStep(trophy, c),
          ],
        ),
        const SizedBox(height: 28),
        Text(_earned(trophy.badges), style: titles.titleLarge),
        if (trophy.legends > 0)
          Text(
              'Earn them all again for ${_nextCrown(trophy.legends)}. Only '
              'workouts after the day you got '
              '${trophy.crowns > 0 ? 'your last crown' : 'Legend'} count.',
              style: const TextStyle(color: kMuted)),
        if (group.note case final note?)
          Text(note, style: const TextStyle(color: kMuted)),
        const SizedBox(height: 14),
      ],
      below: _Tiles(trophy.badges.length,
          (i) => _BadgeTile(trophy.badges[i], color)),
    );
  }
}

/// A color the trophy has or can get, and how many badges it takes.
class _ColorStep extends StatelessWidget {
  const _ColorStep(this.trophy, this.color);

  final Trophy trophy;
  final TrophyColor color;

  @override
  Widget build(BuildContext context) {
    final has = trophy.has(color);
    final needed = trophy.needed(color);
    return MergeSemantics(
      child: SizedBox(
        width: MediaQuery.textScalerOf(context).scale(64),
        child: Column(
          children: [
            TrophyCup(_icon(trophy.group),
                color: color, size: 52, opacity: has ? 1 : 0.3),
            const SizedBox(height: 4),
            Text(color.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: has ? null : kMuted,
                    fontSize: 12,
                    height: 1.15,
                    fontWeight: FontWeight.w700)),
            if (has)
              const Icon(Icons.check_circle,
                  size: 16, color: kGreen, semanticLabel: 'Earned')
            else
              Text('$needed badges',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile(this.badge, this.color);

  final WorkoutBadge badge;
  final TrophyColor? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
          decoration: BoxDecoration(
            color: kSurfaceHigh,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              BadgeMedal(badge, _icon(badge.group), color: color),
              const SizedBox(height: 10),
              Text(badge.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(badge.task,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted, fontSize: 13)),
              const Spacer(),
              const SizedBox(height: 6),
              if (badge.isEarned)
                const Text('Earned',
                    style: TextStyle(
                        color: kGreen, fontWeight: FontWeight.w700)),
              if (badge.legends > 0)
                Text(
                    '${_nextCrown(badge.legends)}: '
                    '${badge.isEarnedAgain ? 'done' : badge.againText ?? 'not yet'}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: badge.isEarnedAgain ? kGreen : null,
                        fontSize: 13))
              else if (!badge.isEarned)
                Text([?badge.progressText, badge.level.label].join(' · '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      );
}
