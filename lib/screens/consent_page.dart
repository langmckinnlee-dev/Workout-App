import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/consent_checks.dart';
import '../widgets/delete_account.dart';
import '../widgets/ui.dart';

/// Shows [child] once the user has agreed to the current terms and policy.
class ConsentGate extends StatelessWidget {
  const ConsentGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) =>
            AppStore.instance.needsConsent ? const ConsentPage() : child,
      );
}

/// For people who signed up before there were terms, or after a change to them.
class ConsentPage extends StatefulWidget {
  const ConsentPage({super.key});

  @override
  State<ConsentPage> createState() => _ConsentPageState();
}

class _ConsentPageState extends State<ConsentPage> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const PageAppBar('Before you continue'),
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              const Text(
                'LiftLog has new terms and a new privacy policy. They cover '
                'sharing workouts with friends, which stays off unless you '
                'turn it on.\n\nPlease read them and tick both boxes to keep '
                'using your log.',
                style: TextStyle(fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 16),
              ConsentChecks(onChanged: (v) => setState(() => _agreed = v)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _agreed ? AppStore.instance.saveConsent : null,
                child: const Text('Continue'),
              ),
              const SizedBox(height: 24),
              const Text(
                "Don't want to agree? You can log off, or delete your account "
                'and everything in it.',
                style: TextStyle(color: kMuted),
              ),
              const SizedBox(height: 4),
              Wrap(
                children: [
                  const TextButton(
                      onPressed: AuthService.signOut, child: Text('Log off')),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: kRed),
                    onPressed: () => deleteAccount(context),
                    child: const Text('Delete my account'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
