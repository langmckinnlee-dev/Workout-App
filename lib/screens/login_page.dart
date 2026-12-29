import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../theme.dart';
import '../widgets/consent_checks.dart';
import '../widgets/ui.dart';

/// No navigation code needed here: when sign-in succeeds, the auth gate in
/// main.dart swaps this screen for the stats page automatically.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _agreed = false;
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final store = AppStore.instance..agreedAtSignIn = true;
    try {
      await AuthService.signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      store.agreedAtSignIn = false;
      if (!AuthService.isCancelled(e) && mounted) {
        setState(() => _error = e.message ?? 'Sign-in failed (${e.code})');
      }
    } catch (e) {
      store.agreedAtSignIn = false;
      if (mounted) setState(() => _error = 'Sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0E4169), kBackground],
            stops: [0, 0.6],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient:
                              const LinearGradient(colors: [kBlue, kGreen]),
                        ),
                        child: const Icon(Icons.fitness_center,
                            size: 42, color: Colors.black),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'LiftLog',
                      style: TextStyle(
                          fontSize: 52, height: 1, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Log your lifts and see what you've trained.",
                      style: TextStyle(fontSize: 18, color: Color(0xFFDDE3EA)),
                    ),
                    const SizedBox(height: 36),
                    _feature(Icons.accessibility_new, kOrange,
                        'A heatmap of 20 muscle groups'),
                    _feature(Icons.emoji_events, kGreen,
                        'Personal bests for every lift'),
                    _feature(Icons.timer_outlined, kBlue,
                        'Set and rest timers built in'),
                    const SizedBox(height: 14),
                    ConsentChecks(
                        onChanged: (v) => setState(() => _agreed = v)),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56)),
                      onPressed: _busy || !_agreed ? null : _signIn,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login),
                      label: const Text('Continue with Google'),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kRed)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _feature(IconData icon, Color color, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            IconBadge(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
