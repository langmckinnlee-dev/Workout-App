import 'package:material_ui/material_ui.dart';

import 'calendar_page.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'water_page.dart';

/// The signed-in app: four tabs along the bottom.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.name, this.email});

  final String? name;
  final String? email;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _water = 2;

  int _tab = 0;

  void _open(int tab) => setState(() => _tab = tab);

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
            selectedIndex: _tab,
            onDestinationSelected: _open,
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
