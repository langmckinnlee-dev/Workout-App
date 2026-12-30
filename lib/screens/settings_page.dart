import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../legal/legal_text.dart';
import '../models/workout.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/delete_account.dart';
import '../widgets/live_builder.dart';
import '../widgets/ui.dart';
import '../widgets/weight_sheet.dart';
import 'legal_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.name, this.email, this.onBack});

  final String? name;
  final String? email;

  /// Goes back to Home. Null hides the button.
  final VoidCallback? onBack;

  Future<void> _editBodyWeight(BuildContext context) async {
    final store = AppStore.instance;
    final current = store.bodyWeight;
    var text = current == null ? '' : formatWeight(current);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final weight = double.tryParse(text.trim());
          final valid = text.trim().isEmpty ||
              (weight != null && weight > 0 && weight < 2000);
          return AlertDialog(
            title: const Text('Body weight'),
            content: TextFormField(
              initialValue: text,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'lb',
                helperText: 'Leave blank to clear it',
                errorText: valid ? null : 'Enter a weight in lb',
              ),
              onChanged: (v) => setDialogState(() => text = v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(ctx, true) : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (saved == true) store.setBodyWeight(double.tryParse(text.trim()));
  }

  Future<void> _copyData(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(
        text: AppStore.instance.exportData(
            name: name,
            email: email,
            friends: FriendsStore.instance.export())));
    messenger.showSnackBar(const SnackBar(
        content: Text('Copied. Paste it into a note or file to keep it.')));
  }

  static const _title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
  static const _value =
      TextStyle(color: kBlue, fontSize: 16, fontWeight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    const gap = SizedBox(height: 14);

    return Scaffold(
      appBar: PageAppBar('Settings',
          leading: onBack == null ? null : BackButton(onPressed: onBack)),
      body: LiveBuilder(
        listenable: store,
        builder: (context) => PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (name != null || email != null) ...[_account(), gap],
              _goal(
                icon: const IconBadge(Icons.local_fire_department,
                    color: kOrange),
                title: 'Weekly workout goal',
                shown: '${store.weeklyGoal} a week',
                unit: 'workouts',
                value: store.weeklyGoal,
                max: 7,
                onChanged: store.setWeeklyGoal,
              ),
              gap,
              _goal(
                icon: const IconBadge(Icons.water_drop),
                title: 'Daily water goal',
                shown: '${store.waterGoal} glasses',
                unit: 'glasses',
                value: store.waterGoal,
                max: 16,
                onChanged: store.setWaterGoal,
              ),
              gap,
              _bodyWeight(context, store),
              // Add more settings here (units, reminders, etc.)
              gap,
              // main.dart shows the login page once signed out.
              _action(const IconBadge(Icons.logout, color: kRed), 'Log off',
                  onTap: AuthService.signOut),
              gap,
              _action(const IconBadge(Icons.copy), 'Copy my data',
                  text: 'Your log, settings, friends, name and email, as text.',
                  onTap: () => _copyData(context)),
              gap,
              _action(const IconBadge(Icons.delete_forever, color: kRed),
                  'Delete my account',
                  text: 'Deletes your workouts and everything else.',
                  onTap: () => deleteAccount(context)),
              const SizedBox(height: 8),
              LegalLinks(more: [
                TextButton(
                  onPressed: () => showLicensePage(
                      context: context, applicationName: 'LiftLog'),
                  child: const Text('Open source licenses'),
                ),
              ]),
              const SizedBox(height: 8),
              const Text(
                kContact,
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _account() => Panel(
        child: Row(
          children: [
            const IconBadge(Icons.person, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name != null) Text(name!, style: _title),
                  if (email != null)
                    Text(email!, style: const TextStyle(color: kMuted)),
                ],
              ),
            ),
          ],
        ),
      );

  /// A goal from 1 to [max], with a slider to change it.
  Widget _goal({
    required Widget icon,
    required String title,
    required String shown,
    required String unit,
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) =>
      Panel(
        child: Column(
          children: [
            Row(
              children: [
                icon,
                const SizedBox(width: 14),
                Expanded(child: Text(title, style: _title)),
                Text(shown, style: _value),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: value.toDouble(),
              min: 1,
              max: max.toDouble(),
              divisions: max - 1,
              inactiveColor: kSurfaceHigh,
              label: '$value',
              semanticFormatterCallback: (v) => '$title, ${v.round()} $unit',
              onChanged: (v) => onChanged(v.round()),
            ),
          ],
        ),
      );

  Widget _bodyWeight(BuildContext context, AppStore store) => Panel(
        onTap: () => store.weightLog.isEmpty
            ? _editBodyWeight(context)
            : showWeightSheet(context, () => _editBodyWeight(context)),
        child: Row(
          children: [
            const IconBadge(Icons.monitor_weight, color: kGreen),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Body weight', style: _title),
                  Text(
                    'Tap to enter it or see how it changed. Counts toward '
                    'volume in bodyweight exercises. Changing it only affects '
                    'new sets.',
                    style: TextStyle(color: kMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              store.bodyWeight == null
                  ? 'Not set'
                  : '${formatWeight(store.bodyWeight!)} lb',
              style: _value,
            ),
          ],
        ),
      );

  Widget _action(Widget icon, String title,
          {String? text, required VoidCallback onTap}) =>
      Panel(
        onTap: onTap,
        child: Row(
          children: [
            icon,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _title),
                  if (text != null)
                    Text(text, style: const TextStyle(color: kMuted)),
                ],
              ),
            ),
          ],
        ),
      );
}
