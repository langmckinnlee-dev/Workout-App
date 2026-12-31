import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../models/duel.dart';
import '../models/fun_fact.dart';
import '../models/home_layout.dart';
import '../models/streak.dart';
import '../models/suggestion.dart';
import '../models/workout.dart';
import '../theme.dart';
import '../widgets/arrange_home.dart';
import '../widgets/badges_panel.dart';
import '../widgets/body_map.dart';
import '../widgets/goal_wheel.dart';
import '../widgets/live_builder.dart';
import '../widgets/loading_view.dart';
import '../widgets/muscle_panel.dart';
import '../widgets/shelf.dart';
import '../widgets/trophy.dart';
import '../widgets/ui.dart';
import '../widgets/week_bars.dart';
import 'lifts_page.dart';
import 'water_page.dart';

/// Everything on Home that has to be loaded first.
const kHomePictures = [
  kSmallCups,
  kShelfPicture,
  kBoardPicture,
  kBodyPicture,
];

/// The Home tab.
class StatsPage extends StatefulWidget {
  const StatsPage(
      {super.key,
      this.name,
      this.scroll,
      this.covered,
      required this.arranger,
      this.onOpenMenu,
      this.onOpenWorkout,
      this.onOpenChallenges,
      this.onOpenSettings});

  /// The signed-in user's full name, for the greeting.
  final String? name;
  final ScrollController? scroll;

  /// Whether to show the loading screen on top, although Home is there.
  final ValueListenable<bool>? covered;

  final HomeArranger arranger;
  final VoidCallback? onOpenMenu;

  /// Opens today's workout.
  final VoidCallback? onOpenWorkout;
  final VoidCallback? onOpenChallenges;
  final VoidCallback? onOpenSettings;

  @override
  State<StatsPage> createState() => StatsPageState();
}

class StatsPageState extends State<StatsPage> {
  static final _uncovered = ValueNotifier(false);
  static const _gap = 14.0;

  HomeArranger get _arranger => widget.arranger;

  /// Shows a section that isn't on Home.
  void openSection(HomeSection section) {
    // There is nothing to see before the first challenge.
    if (section == HomeSection.challenges &&
        FriendsStore.instance.duels.isEmpty) {
      return widget.onOpenChallenges?.call();
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(
          maxWidth: 640, maxHeight: MediaQuery.heightOf(context) * 0.88),
      builder: (_) => ListenableBuilder(
        listenable:
            Listenable.merge([AppStore.instance, FriendsStore.instance]),
        builder: (_, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: _section(section),
        ),
      ),
    );
  }

  /// Closes the sheet of a section first, if it is open.
  VoidCallback _leave(VoidCallback? open) => () {
        Navigator.of(context).popUntil((route) => route.isFirst);
        open?.call();
      };

  String get _greeting {
    final hour = DateTime.now().hour;
    final hello = hour < 5
        ? 'Up late'
        : hour < 12
            ? 'Good morning'
            : hour < 18
                ? 'Good afternoon'
                : 'Good evening';
    final first = widget.name?.trim().split(' ').first ?? '';
    return first.isEmpty ? hello : '$hello, $first';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return Scaffold(
      appBar: _bar(),
      // Rebuilds whenever a store calls notifyListeners().
      body: LiveBuilder(
        listenable: store,
        builder: (context) => Stack(
          children: [
            if (store.loaded) _panels(store.homeLayout),
            ListenableBuilder(
              key: const ValueKey('arrange'),
              listenable: _arranger,
              builder: (context, _) => PopScope(
                canPop: !_arranger.isOpen,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) _arranger.close();
                },
                child: _arranger.isOpen && store.loaded
                    ? Positioned.fill(child: ArrangeHome(_arranger))
                    : const SizedBox(),
              ),
            ),
            ValueListenableBuilder(
              key: const ValueKey('loading'),
              valueListenable: widget.covered ?? _uncovered,
              builder: (context, covered, _) => covered || !store.loaded
                  ? const Positioned.fill(
                      child: Material(color: kBackground, child: LoadingView()))
                  : const SizedBox(),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _bar() => PreferredSize(
        preferredSize: const PageAppBar('').preferredSize,
        child: ListenableBuilder(
          listenable: _arranger,
          builder: (context, _) {
            final arranging = _arranger.isOpen;
            return PageAppBar(
              arranging ? 'Arrange Home' : _greeting,
              leading: DragTarget<HomeSection>(
                onMove: (_) => _arranger.dragToMenu(),
                onLeave: (_) => _arranger.leaveMenu(),
                builder: (context, over, _) => Center(
                  child: IconButton(
                    icon: const Icon(Icons.menu),
                    tooltip: 'Menu',
                    style: _arranger.dragged == null
                        ? null
                        : IconButton.styleFrom(
                            backgroundColor:
                                over.isEmpty ? const Color(0xFF17405A) : kBlue,
                            foregroundColor:
                                over.isEmpty ? Colors.white : Colors.black,
                          ),
                    onPressed: () {
                      _arranger.close();
                      widget.onOpenMenu?.call();
                    },
                  ),
                ),
              ),
              actions: [
                if (arranging)
                  FilledButton(
                      onPressed: _arranger.close, child: const Text('Done'))
                else
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: 'Settings',
                    onPressed: widget.onOpenSettings,
                  ),
              ],
            );
          },
        ),
      );

  Widget _panels(HomeLayout layout) {
    final rows = <Widget>[];
    final sections = layout.home;
    for (var i = 0; i < sections.length; i++) {
      final section = sections[i];
      final next = i + 1 < sections.length ? sections[i + 1] : null;
      final key = ValueKey(section);
      if (section == HomeSection.challenges) {
        // On its own, so that news from friends doesn't draw everything again.
        rows.add(LiveBuilder(
          key: key,
          listenable: FriendsStore.instance,
          builder: (context) => FriendsStore.instance.duels.isEmpty
              ? const SizedBox()
              : _spaced(_draggable(section)),
        ));
      } else if (section.half && (next?.half ?? false)) {
        i++;
        rows.add(_spaced(
          key: key,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                Expanded(child: _draggable(section)),
                Expanded(child: _draggable(next!)),
              ],
            ),
          ),
        ));
      } else {
        rows.add(_spaced(key: key, _draggable(section)));
      }
    }
    return PageBody(
      child: ListView(
        controller: widget.scroll,
        // Everything stays ready. Making the panels again whenever they come
        // into view would interrupt the scrolling.
        scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24 - _gap),
        children: rows.isEmpty ? [_nothingHere()] : rows,
      ),
    );
  }

  Widget _spaced(Widget child, {Key? key}) => Padding(
        key: key,
        padding: const EdgeInsets.only(bottom: _gap),
        child: child,
      );

  Widget _draggable(HomeSection section) => SectionDrag(section,
      arranger: _arranger, child: _section(section));

  Widget _nothingHere() => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Everything is in the menu at the top left.',
                textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
            const SizedBox(height: 14),
            FilledButton(
                onPressed: _arranger.open, child: const Text('Arrange Home')),
          ],
        ),
      );

  Widget _section(HomeSection section) {
    final store = AppStore.instance;
    final today = DateTime.now();
    return switch (section) {
      HomeSection.workout => _hero(store, today),
      HomeSection.challenges => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            for (final duel in FriendsStore.instance.duels)
              _challenge(duel, today),
          ],
        ),
      HomeSection.goal => _goal(store, today),
      HomeSection.week => _week(store, today),
      HomeSection.lifted => _allTime(store),
      HomeSection.water => _water(store, today),
      HomeSection.trophies =>
        BadgesPanel(workouts: store.workouts, bodyWeights: store.weightLog),
      HomeSection.muscles =>
        MusclePanel(workouts: store.workouts, today: today),
    };
  }

  /// Today's workout, with the main button of the app.
  Widget _hero(AppStore store, DateTime today) {
    final started = store.hasWorkout(today);
    final exercises =
        started ? store.exercisesFor(today) : const <Exercise>[];
    final sets = countSets(exercises);
    final volume = store.volumeFor(today);
    final cardio = cardioSeconds(exercises);
    final held = heldSeconds(exercises);
    final past = store.workoutDays();
    final suggestion = started ? null : suggestWorkout(store.workouts, today);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B5FA5), Color(0xFF0A7566)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            started ? "Today's workout" : shortDate(today),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            started
                ? volume == 0 && cardio > 0
                    ? '${formatMinutes(cardio)} of cardio'
                    : volume == 0 && held > 0
                        ? '${formatSeconds(held)} held'
                        : '${formatNumber(volume)} lb'
                : 'Ready to lift?',
            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900),
          ),
          Text(
            started
                ? '${_count(exercises.length, 'exercise')} · '
                    '${_count(sets, 'set')}'
                    '${cardio > 0 ? ' · ${formatMinutes(cardio)} cardio' : ''}'
                : past.isEmpty
                    ? 'Log a workout and watch your muscles light up.'
                    : 'Last workout: ${shortDate(past.first)}',
            style: const TextStyle(fontSize: 15),
          ),
          if (!started && suggestion != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.lightbulb, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    suggestion.type == null
                        ? 'Your muscles are still tired. Rest, or do some '
                            'easy cardio.'
                        : 'Rested and ready: ${suggestion.type!.label}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _leave(widget.onOpenWorkout),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(started ? 'Continue workout' : "Start today's workout"),
          ),
        ],
      ),
    );
  }

  /// How one challenge is going. Tap it to see all of it.
  Widget _challenge(Duel duel, DateTime now) {
    final me = FriendsStore.instance.uid;
    final name = duel.nameOf(duel.otherThan(me));
    final myTurn = duel.isTurnOf(me, now);
    final goal = duel.goal;
    return Panel(
      outline: myTurn ? kBlue : null,
      padding: const EdgeInsets.all(14),
      onTap: _leave(widget.onOpenChallenges),
      child: Row(
        children: [
          IconBadge(
              goal == null || myTurn ? Icons.casino : goalIcon(goal),
              color: kOrange),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You vs $name',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                Text(
                  myTurn
                      ? 'Your turn to spin the wheel!'
                      : goal == null || duel.isOver(now)
                          ? 'Waiting for $name to spin the wheel.'
                          : duel.standing(me),
                ),
                if (goal != null && !duel.isOver(now))
                  Text('${goal.title} · ${duel.timeText(now)}',
                      style: const TextStyle(color: kMuted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: kMuted),
        ],
      ),
    );
  }

  /// Workouts this week out of the goal, and the weeks in a row it was reached.
  Widget _goal(AppStore store, DateTime today) {
    final streak = WeekStreak(store.workoutDays(), today, store.weeklyGoal);
    final left = streak.goal - streak.done;
    return Panel(
      onTap: _leave(widget.onOpenSettings),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Weekly goal',
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              if (streak.weeks > 0) ...[
                const Icon(Icons.local_fire_department, color: kOrange),
                const SizedBox(width: 4),
                Text('${_count(streak.weeks, 'week')} in a row',
                    style: const TextStyle(
                        color: kOrange, fontWeight: FontWeight.w800)),
              ],
            ],
          ),
          Text(
            left <= 0
                ? 'Done! ${_count(streak.done, 'workout')} this week.'
                : '${streak.done} of ${_count(streak.goal, 'workout')}. '
                    '$left to go by Saturday.',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < streak.goal; i++)
                  Expanded(
                    child: Container(
                      height: 12,
                      margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                      decoration: BoxDecoration(
                        color: i < streak.done ? kGreen : kSurfaceHigh,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _week(AppStore store, DateTime today) {
    final days = [
      for (var ago = 6; ago >= 0; ago--)
        DateTime(today.year, today.month, today.day - ago),
    ];
    final total = days.fold<double>(0, (sum, d) => sum + store.volumeFor(d));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Last 7 days', style: Theme.of(context).textTheme.titleLarge),
          Text(
            '${_count(days.where(store.hasWorkout).length, 'workout')} · '
            '${formatNumber(total)} lb',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 16),
          WeekBars(days: [
            for (final d in days)
              (day: d, volume: store.volumeFor(d), trained: store.hasWorkout(d)),
          ]),
        ],
      ),
    );
  }

  Widget _allTime(AppStore store) => Panel(
        onTap: () => Navigator.push(context,
            MaterialPageRoute<void>(builder: (_) => const LiftsPage())),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconBadge(Icons.emoji_events, color: kOrange),
            const SizedBox(height: 14),
            BigStat('${formatNumber(store.allTimeVolume)} lb', 'lifted all time'),
            const SizedBox(height: 6),
            Text(
              heavyComparison(store.allTimeVolume) ?? '1,000 lb is up next',
              style:
                  const TextStyle(color: kOrange, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text('See all exercises',
                style: TextStyle(color: kBlue, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _water(AppStore store, DateTime today) {
    final glasses = store.waterFor(today);
    return Panel(
      onTap: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const WaterPage())),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBadge(Icons.water_drop),
          const SizedBox(height: 14),
          BigStat('$glasses / ${store.waterGoal}', 'glasses today'),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: (glasses / store.waterGoal).clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: kSurfaceHigh,
          ),
        ],
      ),
    );
  }

  String _count(int n, String thing) => '$n $thing${n == 1 ? '' : 's'}';
}
