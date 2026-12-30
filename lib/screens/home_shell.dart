import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../models/workout.dart';
import '../theme.dart';
import '../widgets/arrange_home.dart';
import '../widgets/live_builder.dart';
import '../widgets/loading_view.dart';
import '../widgets/trophy.dart';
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
  const HomeShell({super.key, this.name, this.email, this.prepare = kIsWeb});

  final String? name;
  final String? email;

  /// Whether to show everything once behind the loading screen. Only browsers
  /// need that.
  final bool prepare;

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

  /// Which tabs are on screen, with Settings last. The others don't redraw.
  final _live = [for (var i = 0; i <= _settings; i++) ValueNotifier(i == 0)];
  bool _swiping = false;

  /// Settings isn't made before it's needed.
  bool _openedSettings = false;

  /// The day on the Workout tab.
  final _day = ValueNotifier(dayKey(DateTime.now()));

  /// Made once, so that changing tabs doesn't draw them all again.
  late List<Widget> _tabs = _makeTabs();

  late final AppLifecycleListener _lifecycle;

  final _homeScroll = ScrollController();
  final _home = GlobalKey<StatsPageState>();
  final _scaffold = GlobalKey<ScaffoldState>();
  final _arranger = HomeArranger();

  /// How many tabs next to the open one are made. They stay after that.
  int _ahead = 0;

  /// Whether the loading screen still covers Home, see [_getReady].
  late final _covered =
      ValueNotifier(widget.prepare && AppStore.instance.loaded);
  bool _started = false;

  /// What a phone does for the first time is slow: drawing each kind of thing,
  /// and making a tab. Doing that while someone scrolls makes it stop, so
  /// everything is shown once behind the loading screen.
  Future<void> _getReady() async {
    if (_started || !widget.prepare || !AppStore.instance.loaded) return;
    _started = true;
    _covered.value = true;
    try {
      await _showEverything();
    } finally {
      if (mounted) {
        if (_homeScroll.hasClients) _homeScroll.jumpTo(0);
        _covered.value = false;
        setState(() => _ahead = 0);
        // Not worth waiting for: the trophies open without them too.
        for (final picture in const [kLargeCups, kMedals]) {
          precacheImage(AssetImage(picture), context, onError: (_, _) {});
        }
      }
    }
  }

  Future<void> _showEverything() async {
    await Future.wait([
      for (final picture in kHomePictures)
        precacheImage(AssetImage(picture), context, onError: (_, _) {}),
    ]).timeout(const Duration(seconds: 2), onTimeout: () => const []);

    await WidgetsBinding.instance.endOfFrame;
    while (mounted && _homeScroll.hasClients) {
      final at = _homeScroll.position;
      if (at.pixels >= at.maxScrollExtent) break;
      _homeScroll.jumpTo(math.min(
          at.pixels + at.viewportDimension * 0.8, at.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
    while (mounted && _ahead < _settings - 1) {
      setState(() => _ahead++);
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  void initState() {
    super.initState();
    AppStore.instance.addListener(_getReady);
    // Not before the first frame, because it needs the context.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _getReady();
    });
    // The app can stay open in the background for days.
    _lifecycle = AppLifecycleListener(onResume: _updateDay);
  }

  @override
  void dispose() {
    AppStore.instance.removeListener(_getReady);
    _homeScroll.dispose();
    _arranger.dispose();
    _covered.dispose();
    _lifecycle.dispose();
    _pages.dispose();
    for (final live in _live) {
      live.dispose();
    }
    _day.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (widget.name != old.name || widget.email != old.email) {
      _tabs = _makeTabs();
    }
  }

  /// Moves on to today, unless a workout is still going on past midnight. A
  /// timer that was forgotten doesn't count.
  void _updateDay() {
    final timer = AppStore.instance.timer;
    final busy = (timer.isTimingSet || timer.isResting) &&
        timer.elapsed < const Duration(hours: 4);
    if (!busy) _day.value = dayKey(DateTime.now());
  }

  /// While swiping, the tabs on both sides can be seen too.
  void _updateLive() {
    for (final (i, live) in _live.indexed) {
      live.value = i == _tab ||
          (_swiping && i != _settings && (i - _tab).abs() == 1);
    }
  }

  bool _onScroll(ScrollNotification scroll) {
    if (scroll.depth == 0) {
      if (scroll is ScrollStartNotification) _swiping = true;
      if (scroll is ScrollEndNotification) _swiping = false;
      _updateLive();
    }
    return false;
  }

  void _show(int tab) {
    if (tab == _workout) _updateDay();
    setState(() {
      _tab = tab;
      _openedSettings |= tab == _settings;
    });
    _updateLive();
  }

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
    final added = await addExerciseTo(context, _day.value);
    if (added && mounted) _openWorkout();
  }

  Widget _workoutTab() => LiveBuilder(
        listenable: Listenable.merge([AppStore.instance, _day]),
        builder: (context) => AppStore.instance.loaded
            ? WorkoutPage(
                key: ValueKey(_day.value), date: _day.value, inTab: true)
            // Adding before it has loaded would save over it.
            : const Scaffold(
                appBar: PageAppBar("Today's workout"),
                body: LoadingView(),
              ),
      );

  List<Widget> _makeTabs() => [
        for (final (i, page) in [
          StatsPage(
            key: _home,
            arranger: _arranger,
            onOpenMenu: () => _scaffold.currentState!.openDrawer(),
            name: widget.name,
            scroll: _homeScroll,
            covered: _covered,
            onOpenWorkout: _openWorkout,
            onOpenChallenges: () => _open(_challenges),
            onOpenSettings: () => _open(_settings),
          ),
          CalendarPage(onOpenWorkout: _openWorkout),
          _workoutTab(),
          ChallengesPage(name: widget.name, onOpenWorkout: _openWorkout),
          SettingsPage(
            name: widget.name,
            email: widget.email,
            onBack: () => _open(0),
          ),
        ].indexed)
          _Tab(live: _live[i], child: page),
      ];

  @override
  Widget build(BuildContext context) => PopScope(
        // The back button returns to Home before leaving the app.
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _open(0);
        },
        child: Scaffold(
          key: _scaffold,
          drawer: HomeMenu(
            arranger: _arranger,
            onOpen: (section) => _home.currentState!.openSection(section),
          ),
          // Swiping changes tabs.
          drawerEnableOpenDragGesture: false,
          body: IndexedStack(
            index: _tab == _settings ? 1 : 0,
            children: [
              NotificationListener(
                onNotification: _onScroll,
                child: PageView(
                  allowImplicitScrolling: _ahead > 0,
                  scrollCacheExtent: ScrollCacheExtent.viewport(
                      _ahead.toDouble()),
                  controller: _pages,
                  onPageChanged: _show,
                  children: _tabs.sublist(0, _settings),
                ),
              ),
              _openedSettings ? _tabs[_settings] : const SizedBox(),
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
/// open. It isn't animated and the keyboard can't reach it until it's [live]
/// again.
class _Tab extends StatefulWidget {
  const _Tab({required this.live, required this.child});

  final ValueNotifier<bool> live;
  final Widget child;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ValueListenableBuilder(
      valueListenable: widget.live,
      builder: (context, live, child) => TickerMode(
        enabled: live,
        child: ExcludeFocus(excluding: !live, child: child!),
      ),
      child: LiveScope(live: widget.live, child: widget.child),
    );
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
