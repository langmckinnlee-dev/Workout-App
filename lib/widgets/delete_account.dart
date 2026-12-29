import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'confirm_dialog.dart';

/// Asks once, then deletes everything stored about the user. main.dart shows
/// the login page when it's done.
Future<void> deleteAccount(BuildContext context) async {
  // This page is gone by the time the account is.
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);

  final ok = await confirmDelete(
    context,
    title: 'Delete your account?',
    message: 'All your workouts, water, body weight, settings, friends and '
        "challenges will be deleted for good. This can't be undone.\n\n"
        "To make sure it's you, Google will ask you to sign in again.",
    action: 'Delete account',
  );
  if (!ok || !navigator.mounted) return;

  navigator.push(DialogRoute<void>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Deleting your account...')),
          ],
        ),
      ),
    ),
  ));

  String? message = 'Your account and data were deleted.';
  try {
    await AuthService.deleteAccount();
  } on FirebaseAuthException catch (e) {
    message = AuthService.isCancelled(e)
        ? null
        : e.code == 'user-mismatch'
            ? 'That was a different Google account. Nothing was deleted.'
            : "Your account couldn't be fully deleted. Please try again. "
                '(${e.code})';
  } catch (_) {
    message = "Your account couldn't be fully deleted. Check your internet "
        'connection and try again.';
  }
  navigator.pop();
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
