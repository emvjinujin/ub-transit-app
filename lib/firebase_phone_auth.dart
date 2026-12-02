import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'phone_auth.dart';

/// Firebase owns SMS delivery, verification, session persistence and throttling.
/// The client keeps challenge handles only in memory.
class FirebasePhoneAuthGateway implements PhoneAuthGateway {
  FirebasePhoneAuthGateway(this._auth);

  final FirebaseAuth _auth;
  final Map<String, ConfirmationResult> _webChallenges = {};
  _NativePhoneAttempt? _nativeAttempt;
  int _attempt = 0;
  int? _resendToken;
  String? _lastPhone;

  @override
  bool get isDemo => false;

  static PhoneAccount? _account(User? user) {
    final phone = user?.phoneNumber;
    if (user == null || user.isAnonymous || phone == null || phone.isEmpty) {
      return null;
    }
    return PhoneAccount(
      uid: user.uid,
      phoneNumber: phone,
      displayName: user.displayName,
    );
  }

  @override
  PhoneAccount? get currentAccount => _account(_auth.currentUser);

  @override
  Stream<PhoneAccount?> get accountChanges => _auth.userChanges().map(_account);

  @override
  Future<void> requestCode(
    String phone, {
    required PhoneAuthIntent intent,
    bool resend = false,
    required void Function(PhoneChallenge) onCodeSent,
    required void Function(PhoneAccount) onVerified,
    required void Function(PhoneAuthFailure) onFailure,
    void Function()? onVerificationStarted,
  }) async {
    if (_nativeAttempt?.authenticating == true) {
      onFailure(const PhoneAuthFailure('verification-in-progress'));
      return;
    }
    final attempt = ++_attempt;
    _nativeAttempt = null;
    if (_lastPhone != phone) _resendToken = null;
    _lastPhone = phone;
    _NativePhoneAttempt? native;
    void fail(Object error) {
      final active = native;
      if (attempt != _attempt ||
          active?.closed == true ||
          active?.completed == true ||
          active?.authenticating == true ||
          active?.manual == true) {
        return;
      }
      if (active != null) active.closed = true;
      onFailure(_failure(error));
    }

    try {
      if (kIsWeb) {
        final user = _auth.currentUser;
        final ConfirmationResult result;
        if (intent == PhoneAuthIntent.signup && user?.isAnonymous == true) {
          result = await user!.linkWithPhoneNumber(phone);
        } else {
          result = await _auth.signInWithPhoneNumber(phone);
        }
        if (attempt != _attempt) return;
        // A failed resend leaves the previous SMS usable. Replace its handle
        // only after Firebase has issued a new verification challenge.
        _webChallenges.clear();
        _webChallenges[result.verificationId] = result;
        onCodeSent(
          PhoneChallenge(id: result.verificationId, phoneNumber: phone),
        );
        return;
      }
      if (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS) {
        fail(const PhoneAuthFailure('unsupported-platform'));
        return;
      }
      final active = _NativePhoneAttempt(attempt, phone);
      native = active;
      _nativeAttempt = active;
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: resend ? _resendToken : null,
        verificationCompleted: (credential) async {
          if (attempt != _attempt ||
              active.closed ||
              active.completed ||
              active.manual) {
            return;
          }
          try {
            final account = await _authenticateNative(
              active,
              credential,
              intent,
              onStarted: onVerificationStarted,
            );
            if (attempt == _attempt &&
                !active.manual &&
                !active.completionDelivered) {
              active.completionDelivered = true;
              onVerified(account);
            }
          } catch (error) {
            fail(error);
          }
        },
        verificationFailed: fail,
        codeSent: (verificationId, resendToken) {
          if (attempt != _attempt ||
              active.closed ||
              active.completed ||
              active.manual) {
            return;
          }
          _resendToken = resendToken;
          onCodeSent(PhoneChallenge(id: verificationId, phoneNumber: phone));
        },
        // Auto-retrieval timeout does not mean that the manually entered OTP
        // has expired. Firebase validates the code when it is submitted.
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (error) {
      fail(error);
    }
  }

  @override
  Future<PhoneAccount> verifyCode(
    PhoneChallenge challenge,
    String code, {
    required PhoneAuthIntent intent,
  }) async {
    try {
      if (kIsWeb) {
        final confirmation = _webChallenges[challenge.id];
        if (confirmation == null) {
          throw const PhoneAuthFailure('code-expired');
        }
        final credential = await confirmation.confirm(code);
        final account = _account(credential.user);
        if (account == null) {
          throw const PhoneAuthFailure('verification-failed');
        }
        return account;
      }
      final active = _nativeAttempt;
      if (active == null ||
          active.id != _attempt ||
          active.phone != challenge.phoneNumber) {
        throw const PhoneAuthFailure('code-expired');
      }
      // Manual submission owns subsequent completion. Native auto callbacks
      // from the original request must not start a second SDK mutation.
      active.manual = true;
      return await _authenticateNative(
        active,
        PhoneAuthProvider.credential(
          verificationId: challenge.id,
          smsCode: code,
        ),
        intent,
      );
    } catch (error) {
      throw _failure(error);
    }
  }

  Future<PhoneAccount> _authenticateNative(
    _NativePhoneAttempt attempt,
    PhoneAuthCredential credential,
    PhoneAuthIntent intent, {
    void Function()? onStarted,
  }) {
    final existing = attempt.authentication;
    if (existing != null) return existing;
    final result = Completer<PhoneAccount>();
    attempt.authentication = result.future;
    attempt.authenticating = true;
    unawaited(() async {
      try {
        // Set ownership before notifying the UI or calling Firebase, so a
        // synchronous cancel cannot invalidate an SDK sign-in in progress.
        onStarted?.call();
        final account = await _authenticate(credential, intent);
        attempt.completed = true;
        attempt.authenticating = false;
        result.complete(account);
      } catch (error, stack) {
        // Failed manual codes can retry. A successful future stays cached so
        // overlapping automatic/manual paths cannot sign in or link twice.
        attempt.authentication = null;
        attempt.authenticating = false;
        result.completeError(error, stack);
      }
    }());
    return result.future;
  }

  Future<PhoneAccount> _authenticate(
    PhoneAuthCredential credential,
    PhoneAuthIntent intent,
  ) async {
    final user = _auth.currentUser;
    final UserCredential result;
    if (intent == PhoneAuthIntent.signup && user?.isAnonymous == true) {
      // Linking preserves the existing guest's Firestore UID and documents.
      result = await user!.linkWithCredential(credential);
    } else {
      result = await _auth.signInWithCredential(credential);
    }
    final account = _account(result.user);
    if (account == null) throw const PhoneAuthFailure('verification-failed');
    return account;
  }

  static PhoneAuthFailure _failure(Object error) {
    if (error is FirebaseAuthException) {
      debugPrint('PHONE AUTH EXC: code=${error.code}, msg=${error.message}');
    } else {
      debugPrint('PHONE AUTH ERR: $error');
    }
    if (error is PhoneAuthFailure) return error;
    if (error is FirebaseAuthException) {
      return PhoneAuthFailure(switch (error.code) {
        'invalid-verification-code' => 'invalid-code',
        'invalid-verification-id' || 'session-expired' => 'code-expired',
        'credential-already-in-use' ||
        'account-exists-with-different-credential' => 'phone-already-in-use',
        'network-request-failed' => 'network',
        'too-many-requests' => 'too-many-requests',
        'quota-exceeded' => 'quota-exceeded',
        'operation-not-allowed' ||
        'app-not-authorized' ||
        'unauthorized-domain' ||
        'invalid-app-credential' ||
        'missing-app-credential' ||
        'captcha-check-failed' => 'configuration',
        _ => error.code,
      });
    }
    return const PhoneAuthFailure('verification-failed');
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (_account(user) == null) {
      throw const PhoneAuthFailure('not-authenticated');
    }
    try {
      await user!.updateDisplayName(name);
    } catch (error) {
      throw _failure(error);
    }
  }

  @override
  Future<void> signOut() async {
    if (_nativeAttempt?.authenticating == true) {
      throw const PhoneAuthFailure('verification-in-progress');
    }
    try {
      await _auth.signOut();
      cancelPending();
    } catch (error) {
      throw _failure(error);
    }
  }

  @override
  void cancelPending() {
    if (_nativeAttempt?.authenticating == true) return;
    _attempt++;
    _nativeAttempt = null;
    _webChallenges.clear();
  }

  @override
  void dispose() => cancelPending();
}

class _NativePhoneAttempt {
  _NativePhoneAttempt(this.id, this.phone);

  final int id;
  final String phone;
  Future<PhoneAccount>? authentication;
  bool authenticating = false;
  bool manual = false;
  bool completed = false;
  bool completionDelivered = false;
  bool closed = false;
}

/// Keeps the auth UI recoverable when Firebase has no platform configuration.
class UnavailablePhoneAuthGateway implements PhoneAuthGateway {
  const UnavailablePhoneAuthGateway();

  @override
  bool get isDemo => false;
  @override
  PhoneAccount? get currentAccount => null;
  @override
  Stream<PhoneAccount?> get accountChanges => const Stream.empty();

  @override
  Future<void> requestCode(
    String phone, {
    required PhoneAuthIntent intent,
    bool resend = false,
    required void Function(PhoneChallenge) onCodeSent,
    required void Function(PhoneAccount) onVerified,
    required void Function(PhoneAuthFailure) onFailure,
    void Function()? onVerificationStarted,
  }) async => onFailure(const PhoneAuthFailure('configuration'));

  @override
  Future<PhoneAccount> verifyCode(
    PhoneChallenge challenge,
    String code, {
    required PhoneAuthIntent intent,
  }) async => throw const PhoneAuthFailure('configuration');
  @override
  Future<void> updateDisplayName(String name) async =>
      throw const PhoneAuthFailure('configuration');
  @override
  Future<void> signOut() async {}
  @override
  void cancelPending() {}
  @override
  void dispose() {}
}
