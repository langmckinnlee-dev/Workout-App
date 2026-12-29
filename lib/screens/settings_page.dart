import 'package:flutter_application_1/data/app_store.dart';
import 'package:flutter_application_1/data/friends_store.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../legal/legal_text.dart';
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

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    const title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    const value = TextStyle(
        color: kBlue, fontSize: 16, fontWeight: FontWeight.w700);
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
              if (name != null || email != null) ...[
                Panel(
                  child: Row(
                    children: [
                      const IconBadge(Icons.person, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (name != null) Text(name!, style: title),
                            if (email != null)
                              Text(email!,
                                  style: const TextStyle(color: kMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                gap,
              ],
              Panel(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const IconBadge(Icons.local_fire_department,
                            color: kOrange),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text('Weekly workout goal', style: title),
                        ),
                        Text('${store.weeklyGoal} a week', style: value),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: store.weeklyGoal.toDouble(),
                      min: 1,
                      max: 7,
                      divisions: 6,
                      inactiveColor: kSurfaceHigh,
                      label: '${store.weeklyGoal}',
                      semanticFormatterCallback: (v) =>
                          'Weekly workout goal, ${v.round()} workouts',
                      onChanged: (v) => store.setWeeklyGoal(v.round()),
                    ),
                  ],
                ),
              ),
              gap,
              Panel(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const IconBadge(Icons.water_drop),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text('Daily water goal', style: title),
                        ),
                        Text('${store.waterGoal} glasses', style: value),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: store.waterGoal.toDouble(),
                      min: 1,
                      max: 16,
                      divisions: 15,
                      inactiveColor: kSurfaceHigh,
                      label: '${store.waterGoal}',
                      semanticFormatterCallback: (v) =>
                          'Daily water goal, ${v.round()} glasses',
                      onChanged: (v) => store.setWaterGoal(v.round()),
                    ),
                  ],
                ),
              ),
              gap,
              Panel(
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
                          Text('Body weight', style: title),
                          Text(
                            'Tap to enter it or see how it changed. Counts '
                            'toward volume in bodyweight exercises. Changing '
                            'it only affects new sets.',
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
                      style: value,
                    ),
                  ],
                ),
              ),
              // Add more settings here (units, reminders, etc.)
              gap,
              // main.dart shows the login page once signed out.
              const Panel(
                onTap: AuthService.signOut,
                child: Row(
                  children: [
                    IconBadge(Icons.logout, color: kRed),
                    SizedBox(width: 14),
                    Text('Log off', style: title),
                  ],
                ),
              ),
              gap,
              Panel(
                onTap: () => _copyData(context),
                child: const Row(
                  children: [
                    IconBadge(Icons.copy),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Copy my data', style: title),
                          Text(
                              'Your log, settings, friends, name and email, '
                              'as text.',
                              style: TextStyle(color: kMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              gap,
              Panel(
                onTap: () => deleteAccount(context),
                child: const Row(
                  children: [
                    IconBadge(Icons.delete_forever, color: kRed),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Delete my account', style: title),
                          Text('Deletes your workouts and everything else.',
                              style: TextStyle(color: kMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final doc in kLegalDocuments)
                    TextButton(
                      onPressed: () => openLegal(context, doc),
                      child: Text(doc.title),
                    ),
                  TextButton(
                    onPressed: () => showLicensePage(
                        context: context, applicationName: 'LiftLog'),
                    child: const Text('Open source licenses'),
                  ),
                ],
              ),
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
}
