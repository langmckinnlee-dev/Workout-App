import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';

/// Thin wrapper around Firebase Auth so screens never touch it directly.
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static Future<void>? _googleInit;

  static User? get user => _auth.currentUser;

  static Future<void> _initGoogle() =>
      _googleInit ??= GoogleSignIn.instance.initialize();

  /// True if the user closed the Google sign-in themselves.
  static bool isCancelled(FirebaseAuthException e) => const {
        'canceled',
        'cancelled',
        'cancelled-popup-request',
        'popup-closed-by-user',
        'web-context-canceled',
        'web-context-cancelled',
      }.contains(e.code);

  static GoogleAuthProvider get _provider => GoogleAuthProvider()
    ..setCustomParameters({'prompt': 'select_account'});

  /// Asks for a Google account on a phone.
  static Future<AuthCredential> _askGoogle() async {
    await _initGoogle();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw FirebaseAuthException(code: 'canceled'); // see isCancelled
      }
      rethrow;
    }
  }

  static Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(_provider);
    } else {
      await _auth.signInWithCredential(await _askGoogle());
    }
  }

  /// Deletes everything the user stored, then the account. Google has to
  /// confirm who it is first, so nothing is deleted if that fails.
  static Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    if (kIsWeb) {
      await user.reauthenticateWithPopup(_provider);
    } else {
      await user.reauthenticateWithCredential(await _askGoogle());
    }

    final store = AppStore.instance;
    try {
      await FriendsStore.instance.turnOff();
      await store.deleteEverything();
      await user.delete();
    } catch (_) {
      store.reload(); // show what is still there
      rethrow;
    }
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.disconnect();
      } catch (_) {
        // The account is already gone, so this doesn't matter.
      }
    }
  }

  static Future<void> signOut() async {
    if (!kIsWeb) {
      await _initGoogle();
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }
}