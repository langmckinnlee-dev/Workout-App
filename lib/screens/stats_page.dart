import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../models/duel.dart';
import '../models/fun_fact.dart';
import '../models/streak.dart';
import '../models/suggestion.dart';
import '../models/workout.dart';
import '../theme.dart';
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
      this.onOpenWorkout,
      this.onOpenChallenges,
      this.onOpenSettings});

  /// The signed-in user's full name, for the greeting.
  final String? name;
  final ScrollController? scroll;

  /// Whether to show the loading screen on top, although Home is there.
  final ValueListenable<bool>? covered;

  /// Opens today's workout.
  final VoidCallback? onOpenWorkout;
  final VoidCallback? onOpenChallenges;
  final VoidCallback? onOpenSettings;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  static final _uncovered = ValueNotifier(false);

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
      appBar: PageAppBar(_greeting, actions: [
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: widget.onOpenSettings,
        ),
      ]),
      // Rebuilds whenever a store calls notifyListeners().
      body: LiveBuilder(
        listenable: store,
        builder: (context) => Stack(
          children: [
            if (store.loaded) _panels(store),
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

  Widget _panels(AppStore store) {
    final today = DateTime.now();
    const gap = SizedBox(height: 14);
    return PageBody(
      child: ListView(
        controller: widget.scroll,
        // Everything stays ready. Making the panels again whenever they
        // come into view would interrupt the scrolling.
        scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _hero(store, today),
          gap,
          // On its own, so that news from friends doesn't draw everything
          // again.
          LiveBuilder(
            listenable: FriendsStore.instance,
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final duel in FriendsStore.instance.duels) ...[
                  _challenge(duel, today),
                  gap,
                ],
              ],
            ),
          ),
          _goal(store, today),
          gap,
          _week(store, today),
          gap,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _allTime(store)),
                const SizedBox(width: 14),
                Expanded(child: _water(store, today)),
              ],
            ),
          ),
          gap,
          BadgesPanel(
              workouts: store.workouts, bodyWeights: store.weightLog),
          gap,
          MusclePanel(workouts: store.workouts, today: today),
        ],
      ),
    );
  }

  /// Today's workout, with the main button of the app.
  Widget _hero(AppStore store, DateTime today) {
    final started = store.hasWorkout(today);
    final exercises =
        started ? store.exercisesFor(today) : const <Exercise>[];
    final sets = countSets(exercises);
    final volume = store.volumeFor(today);
    final cardio = cardioSeconds(exercises);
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
            onPressed: widget.onOpenWorkout,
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
      onTap: widget.onOpenChallenges,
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
      onTap: widget.onOpenSettings,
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
            '${_count(store.workoutsThisWeek, 'workout')} · '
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
