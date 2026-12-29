import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../models/workout.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'calendar_page.dart';
import 'challenges_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'workout_page.dart';

/// The signed-in app: four tabs along the bottom, which can also be swiped
/// between, with a plus button in the middle that adds an exercise to today's
/// workout. Settings and water open from Home.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.name, this.email});

  final String? name;
  final String? email;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _workout = 2;
  static const _challenges = 3;
  static const _settings = 4; // not in the bar, and can't be swiped to

  /// Where the plus button is in the bar. It isn't a tab.
  static const _plus = 2;

  int _tab = 0;
  final _pages = PageController();

  /// The day on the Workout tab.
  DateTime _day = dayKey(DateTime.now());

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app can stay open in the background for days.
    _lifecycle = AppLifecycleListener(onResume: () => setState(_updateDay));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pages.dispose();
    super.dispose();
  }

  /// Moves on to today, unless a workout is still going on past midnight. A
  /// timer that was forgotten doesn't count.
  void _updateDay() {
    final timer = AppStore.instance.timer;
    final busy = (timer.isTimingSet || timer.isResting) &&
        timer.elapsed < const Duration(hours: 4);
    if (!busy) _day = dayKey(DateTime.now());
  }

  void _show(int tab) => setState(() {
        if (tab == _workout) _updateDay();
        _tab = tab;
      });

  void _open(int tab) {
    _show(tab);
    if (tab != _settings) _pages.jumpToPage(tab);
  }

  void _openWorkout() => _open(_workout);

  /// Closing the picker goes back to the same tab. Picking an exercise opens
  /// today's workout, ready to log it.
  Future<void> _addExercise() async {
    // Adding before today's workout has loaded would save over it.
    if (!AppStore.instance.loaded) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Still loading your workouts. Try again in a moment.')));
      return;
    }
    _updateDay();
    final added = await addExerciseTo(context, _day);
    if (added && mounted) _openWorkout();
  }

  /// Only built while it's on screen. Unsaved sets and the timer are kept by the
  /// store.
  Widget _workoutTab() => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) => AppStore.instance.loaded
            ? WorkoutPage(key: ValueKey(_day), date: _day, inTab: true)
            // Adding before it has loaded would save over it.
            : const Scaffold(
                appBar: PageAppBar("Today's workout"),
                body: Center(child: CircularProgressIndicator()),
              ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        // The back button returns to Home before leaving the app.
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _open(0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: _tab == _settings ? 1 : 0,
            children: [
              PageView(
                controller: _pages,
                onPageChanged: _show,
                children: [
                  _KeepPage(
                    active: _tab == 0,
                    child: StatsPage(
                      name: widget.name,
                      onOpenWorkout: _openWorkout,
                      onOpenChallenges: () => _open(_challenges),
                      onOpenSettings: () => _open(_settings),
                    ),
                  ),
                  _KeepPage(
                    active: _tab == 1,
                    child: CalendarPage(onOpenWorkout: _openWorkout),
                  ),
                  _workoutTab(),
                  _KeepPage(
                    active: _tab == _challenges,
                    child: ChallengesPage(
                        name: widget.name, onOpenWorkout: _openWorkout),
                  ),
                ],
              ),
              SettingsPage(
                name: widget.name,
                email: widget.email,
                onBack: () => _open(0),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab == _settings
                ? 0
                : _tab < _plus
                    ? _tab
                    : _tab + 1,
            onDestinationSelected: (i) => i == _plus
                ? _addExercise()
                : _open(i < _plus ? i : i - 1),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Calendar',
              ),
              const NavigationDestination(
                icon: _PlusIcon(),
                label: 'Add',
                tooltip: 'Add exercise',
              ),
              const NavigationDestination(
                icon: Icon(Icons.fitness_center_outlined),
                selectedIcon: Icon(Icons.fitness_center),
                label: 'Workout',
                tooltip: "Today's workout",
              ),
              const NavigationDestination(
                icon: _ChallengesIcon(Icons.emoji_events_outlined),
                selectedIcon: _ChallengesIcon(Icons.emoji_events),
                label: 'Challenges',
              ),
            ],
          ),
        ),
      );
}

/// Keeps a tab as it was, like the month in the calendar, while another one is
/// open. The keyboard can't reach it until it's [active] again.
class _KeepPage extends StatefulWidget {
  const _KeepPage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_KeepPage> createState() => _KeepPageState();
}

class _KeepPageState extends State<_KeepPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ExcludeFocus(excluding: !widget.active, child: widget.child);
  }
}

/// Shows how many friend requests and invitations are waiting.
class _ChallengesIcon extends StatelessWidget {
  const _ChallengesIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: FriendsStore.instance,
        builder: (context, _) {
          final count = FriendsStore.instance.waitingCount;
          return Badge.count(
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: kOrange,
            textColor: Colors.black,
            child: Icon(icon),
          );
        },
      );
}

class _PlusIcon extends StatelessWidget {
  const _PlusIcon();

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 32,
        decoration: BoxDecoration(
          color: kBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.add, color: Colors.black, size: 26),
      );
}
