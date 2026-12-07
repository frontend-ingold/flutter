import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../online/online_service.dart';
import 'cloud_service.dart';

enum SocialProvider { google, facebook }

class SignInResult {
  const SignInResult.ok(this.displayName)
      : error = null,
        cancelled = false;
  const SignInResult.fail(this.error)
      : displayName = null,
        cancelled = false;
  const SignInResult.cancelled()
      : displayName = null,
        error = null,
        cancelled = true;

  final String? displayName;
  final String? error;
  final bool cancelled;
  bool get success => error == null && !cancelled;
}

/// Google / Facebook sign-in with the native SDKs, then exchanged for a
/// Firebase credential. A guest (anonymous) account is upgraded in place, so
/// the player keeps the same id for online rooms.
///
/// Needs the providers enabled in Firebase Console > Authentication, the
/// app's SHA-1 added in Firebase, and the Facebook app id in
/// android/app/src/main/res/values/facebook.xml.
class AuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static bool _googleReady = false;

  static Future<SignInResult> signIn(SocialProvider p) async {
    if (!OnlineService.available) {
      return const SignInResult.fail('Sign-in needs an internet connection');
    }
    try {
      final AuthCredential credential;
      switch (p) {
        case SocialProvider.google:
          if (!_googleReady) {
            await GoogleSignIn.instance.initialize();
            _googleReady = true;
          }
          final acct = await GoogleSignIn.instance.authenticate();
          final idToken = acct.authentication.idToken;
          if (idToken == null) {
            return const SignInResult.fail('Google sign-in failed (no token)');
          }
          credential = GoogleAuthProvider.credential(idToken: idToken);
        case SocialProvider.facebook:
          final r = await FacebookAuth.instance
              .login(permissions: ['public_profile', 'email']);
          if (r.status == LoginStatus.cancelled) {
            return const SignInResult.cancelled();
          }
          final token = r.accessToken?.tokenString;
          if (r.status != LoginStatus.success || token == null) {
            return SignInResult.fail(r.message ?? 'Facebook sign-in failed');
          }
          credential = FacebookAuthProvider.credential(token);
      }

      final user = _auth.currentUser;
      UserCredential cred;
      if (user != null && user.isAnonymous) {
        try {
          cred = await user.linkWithCredential(credential);
        } on FirebaseAuthException catch (e) {
          // This account already exists: sign in to it instead.
          if (e.code == 'credential-already-in-use') {
            cred = await _auth.signInWithCredential(e.credential ?? credential);
          } else {
            rethrow;
          }
        }
      } else {
        cred = await _auth.signInWithCredential(credential);
      }
      await CloudService.pull(); // bring this account's cloud save, if any
      return SignInResult.ok(cred.user?.displayName ?? '');
    } on GoogleSignInException catch (e) {
      return e.code == GoogleSignInExceptionCode.canceled
          ? const SignInResult.cancelled()
          : SignInResult.fail('Google sign-in failed (${e.code.name})');
    } on FirebaseAuthException catch (e) {
      return switch (e.code) {
        'operation-not-allowed' => SignInResult.fail(
            '${p.name} sign-in is not enabled yet (Firebase Console)'),
        'account-exists-with-different-credential' => const SignInResult.fail(
            'This email is already used with another sign-in method'),
        'network-request-failed' =>
          const SignInResult.fail('No internet connection'),
        _ => SignInResult.fail(e.message ?? 'Sign-in failed'),
      };
    } catch (_) {
      return const SignInResult.fail('Sign-in failed');
    }
  }

  /// "google.com" / "facebook.com" / null for guests.
  static String? get providerLabel {
    if (!OnlineService.available) return null;
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous) return null;
    for (final i in u.providerData) {
      if (i.providerId == 'google.com') return 'Google';
      if (i.providerId == 'facebook.com') return 'Facebook';
    }
    return null;
  }

  static String? get email =>
      OnlineService.available ? _auth.currentUser?.email : null;
}
