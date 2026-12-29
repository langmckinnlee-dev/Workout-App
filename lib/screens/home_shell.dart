import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../theme.dart';
import 'calendar_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'water_page.dart';
import 'workout_page.dart';

/// The signed-in app: four tabs along the bottom, with a plus button in the
/// middle that adds an exercise to today's workout.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.name, this.email});

  final String? name;
  final String? email;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _water = 2;

  /// Where the plus button is in the bar. It isn't a tab.
  static const _plus = 2;

  int _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

  /// Closing the picker goes back to the same tab. Picking an exercise opens
  /// today's workout, ready to log it.
  Future<void> _addExercise() async {
    // Adding before today's workout has loaded would save over it.
    if (!AppStore.instance.loaded) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Still loading your workouts. Try again in a moment.')));
      return;
    }
    final today = DateTime.now();
    final added = await addExerciseTo(context, today);
    if (!added || !mounted) return;
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => WorkoutPage(date: today)));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // The back button returns to Home before leaving the app.
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _open(0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              StatsPage(name: widget.name, onOpenWater: () => _open(_water)),
              const CalendarPage(),
              const WaterPage(),
              SettingsPage(name: widget.name, email: widget.email),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab < _plus ? _tab : _tab + 1,
            onDestinationSelected: (i) => i == _plus
                ? _addExercise()
                : _open(i < _plus ? i : i - 1),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Calendar',
              ),
              NavigationDestination(
                icon: _PlusIcon(),
                label: 'Add',
                tooltip: 'Add exercise',
              ),
              NavigationDestination(
                icon: Icon(Icons.water_drop_outlined),
                selectedIcon: Icon(Icons.water_drop),
                label: 'Water',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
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
