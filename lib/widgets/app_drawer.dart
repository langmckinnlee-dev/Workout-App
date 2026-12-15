import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/screens/calendar_page.dart';
import 'package:flutter_application_1/screens/settings_page.dart';
import 'package:flutter_application_1/screens/water_page.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The slide-out menu. Putting it in `Scaffold.drawer` automatically gives the
/// AppBar a menu button in the top-left corner.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.pop(context); // close the drawer
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.user;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LiftLog',
                      style: TextStyle(
                          color: kBlue,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  if (user?.displayName != null)
                    Text(user!.displayName!,
                        style: const TextStyle(color: Colors.white)),
                  if (user?.email != null)
                    Text(user!.email!,
                        style: const TextStyle(color: Colors.white54)),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Stats'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Calendar'),
              onTap: () => _open(context, const CalendarPage()),
            ),
            ListTile(
              leading: const Icon(Icons.water_drop_outlined),
              title: const Text('Water'),
              onTap: () => _open(context, const WaterPage()),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () => _open(context, const SettingsPage()),
            ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log off'),
              // The auth gate in main.dart shows the login page once signed out.
              onTap: AuthService.signOut,
            ),
          ],
        ),
      ),
    );
  }
}
