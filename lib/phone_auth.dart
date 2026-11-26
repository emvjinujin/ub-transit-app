import 'dart:async';

import 'package:flutter/foundation.dart';

enum PhoneAuthIntent { login, signup }

class PhoneAccount {
  const PhoneAccount({
    required this.uid,
    required this.phoneNumber,
    this.displayName,
    this.isDemo = false,
  });

  final String uid;
  final String phoneNumber;
  final String? displayName;
  final bool isDemo;
}

class PhoneChallenge {
  const PhoneChallenge({required this.id, required this.phoneNumber});

  final String id;
  final String phoneNumber;
}

class PhoneAuthFailure implements Exception {
  const PhoneAuthFailure(this.code);

  final String code;
}

abstract class PhoneAuthGateway {
  bool get isDemo;
  PhoneAccount? get currentAccount;
  Stream<PhoneAccount?> get accountChanges;

  /// Automatic authentication must notify [onVerificationStarted] before an
  /// SDK sign-in/link begins; that mutation cannot safely be cancelled.
  Future<void> requestCode(
    String phone, {
    required PhoneAuthIntent intent,
    bool resend = false,
    required void Function(PhoneChallenge) onCodeSent,
    required void Function(PhoneAccount) onVerified,
    required void Function(PhoneAuthFailure) onFailure,
    void Function()? onVerificationStarted,
  });

  Future<PhoneAccount> verifyCode(
    PhoneChallenge challenge,
    String code, {
    required PhoneAuthIntent intent,
  });

  Future<void> updateDisplayName(String name);
  Future<void> signOut();
  void cancelPending();
  void dispose();
}

/// Accepts an eight-digit Mongolian number or its +976 international form.
/// It validates the input shape; the provider establishes actual ownership.
String? normalizeMongolianPhone(String input) {
  final trimmed = input.trim();
  if (RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(input) ||
      !RegExp(r'^[+0-9 ()\-\u00A0]+$').hasMatch(trimmed)) {
    return null;
  }
  final compact = trimmed.replaceAll(RegExp(r'[ ()\-\u00A0]'), '');
  final local = compact.startsWith('+976') ? compact.substring(4) : compact;
  return RegExp(r'^[1-9][0-9]{7}$').hasMatch(local) ? '+976$local' : null;
}

/// The provider owns credentials and persistence. The controller retains only
/// an account summary and the current verification challenge in memory.
class PhoneAuthController extends ChangeNotifier {
  PhoneAuthController({
    required this.gateway,
    DateTime Function()? now,
    this.resendDelay = const Duration(seconds: 60),
    this.requestTimeout = const Duration(seconds: 70),
    this.enableCountdownTimer = true,
    this.disposeGateway = true,
  }) : _now = now ?? DateTime.now,
       _user = gateway.currentAccount {
    if (resendDelay.isNegative || requestTimeout <= Duration.zero) {
      throw ArgumentError(
        'Use a nonnegative resend delay and positive timeout.',
      );
    }
    _subscription = gateway.accountChanges.listen(
      (account) {
        if (_disposed) return;
        _user = account;
        _notify();
      },
      onError: (Object error) {
        if (_disposed) return;
        _error = 'service-unavailable';
        _notify();
      },
    );
  }

  final PhoneAuthGateway gateway;
  final DateTime Function() _now;
  final Duration resendDelay;
  final Duration requestTimeout;
  final bool enableCountdownTimer;
  final bool disposeGateway;
  late final StreamSubscription<PhoneAccount?> _subscription;
  PhoneAccount? _user;
  PhoneChallenge? _challenge;
  String? _pendingPhone;
  String? _displayName;
  PhoneAuthIntent _intent = PhoneAuthIntent.login;
  String? _error;
  String? _profileWarning;
  DateTime? _nextResendAt;
  String? _lastCodePhone;
  Timer? _countdown;
  Timer? _requestWatchdog;
  Completer<bool>? _requestResult;
  bool _isBusy = false;
  bool _authenticationInProgress = false;
  bool _awaitingCode = false;
  bool _disposed = false;
  int _operation = 0;

  bool get isDemo => gateway.isDemo;
  PhoneAccount? get user => _user;
  bool get isBusy => _isBusy;
  bool get awaitingCode => _awaitingCode && _user == null;
  bool get canResend =>
      awaitingCode && !_isBusy && _pendingPhone != null && resendSeconds == 0;
  String? get pendingPhone => _pendingPhone;
  PhoneAuthIntent get intent => _intent;
  String? get displayName => _displayName;
  String? get error => _error;
  String? get profileWarning => _profileWarning;

  int get resendSeconds {
    final until = _nextResendAt;
    if (until == null) return 0;
    final milliseconds = until.difference(_now()).inMilliseconds;
    return milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
  }

  Future<bool> requestCode({
    required String phone,
    required PhoneAuthIntent intent,
    String? name,
  }) async {
    if (_disposed || _isBusy) return false;
    if (_user != null) return _reject('already-authenticated');
    final normalized = normalizeMongolianPhone(phone);
    if (normalized == null) return _reject('invalid-phone-number');
    final cleanName = name?.trim();
    if (intent == PhoneAuthIntent.signup &&
        cleanName != null &&
        (cleanName.runes.length > 40 ||
            RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(name!))) {
      return _reject('invalid-name');
    }
    if (normalized == _lastCodePhone && resendSeconds > 0) {
      return _reject('resend-too-soon');
    }
    _pendingPhone = normalized;
    _intent = intent;
    _displayName =
        intent == PhoneAuthIntent.signup && cleanName?.isNotEmpty == true
        ? cleanName
        : null;
    _challenge = null;
    _awaitingCode = false;
    return _send(resend: false);
  }

  Future<bool> resendCode() async {
    if (_disposed || _isBusy) return false;
    if (!awaitingCode || _pendingPhone == null) {
      return _reject('missing-verification');
    }
    if (resendSeconds > 0) return _reject('resend-too-soon');
    return _send(resend: true);
  }

  Future<bool> _send({required bool resend}) async {
    final phone = _pendingPhone!;
    final operation = ++_operation;
    final result = Completer<bool>();
    _requestResult = result;
    _isBusy = true;
    _authenticationInProgress = false;
    _error = null;
    _profileWarning = null;
    var codeSent = false;
    var verified = false;
    _requestWatchdog?.cancel();
    _requestWatchdog = Timer(requestTimeout, () {
      if (!_current(operation) ||
          result.isCompleted ||
          _authenticationInProgress) {
        return;
      }
      gateway.cancelPending();
      _failRequest(operation, 'request-timeout');
    });
    _notify();
    try {
      final sending = gateway.requestCode(
        phone,
        intent: _intent,
        resend: resend,
        onVerificationStarted: () {
          if (!_current(operation) || verified || _user != null) return;
          // An SDK sign-in cannot be cancelled once it starts. Protect its
          // ownership until the provider reports success or failure.
          _authenticationInProgress = true;
          _isBusy = true;
          _requestWatchdog?.cancel();
          _error = null;
          _notify();
        },
        onCodeSent: (challenge) {
          if (!_current(operation) || codeSent || verified || _user != null) {
            return;
          }
          if (challenge.phoneNumber != phone || challenge.id.isEmpty) {
            _failRequest(operation, 'service-unavailable');
            return;
          }
          codeSent = true;
          _requestWatchdog?.cancel();
          _challenge = challenge;
          _awaitingCode = true;
          _isBusy = _authenticationInProgress;
          _lastCodePhone = phone;
          _nextResendAt = _now().add(resendDelay);
          _startCountdown();
          _error = null;
          if (!result.isCompleted) result.complete(true);
          _notify();
        },
        onVerified: (account) {
          if (!_current(operation) ||
              verified ||
              account.phoneNumber != phone) {
            return;
          }
          verified = true;
          _requestWatchdog?.cancel();
          unawaited(
            _finishVerification(operation, account).then((accepted) {
              if (!result.isCompleted) result.complete(accepted);
            }),
          );
        },
        onFailure: (failure) {
          if (!_current(operation) || verified) return;
          _authenticationInProgress = false;
          _failRequest(operation, failure.code);
        },
      );
      unawaited(
        sending.catchError((Object failure) {
          if (_authenticationInProgress) return;
          _failRequest(operation, _failureCode(failure));
        }),
      );
    } catch (failure) {
      if (!_authenticationInProgress) {
        _failRequest(operation, _failureCode(failure));
      }
    }
    return result.future;
  }

  Future<bool> verifyCode(String code) async {
    if (_disposed || _isBusy) return false;
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      return _reject('invalid-verification-code');
    }
    final challenge = _challenge;
    if (!awaitingCode || challenge == null) {
      return _reject(
        _awaitingCode ? 'session-expired' : 'missing-verification',
      );
    }
    final operation = ++_operation;
    _requestWatchdog?.cancel();
    _isBusy = true;
    _authenticationInProgress = true;
    _error = null;
    _notify();
    try {
      final account = await gateway.verifyCode(
        challenge,
        code,
        intent: _intent,
      );
      if (!_current(operation)) return false;
      if (account.phoneNumber != challenge.phoneNumber) {
        _authenticationInProgress = false;
        _isBusy = false;
        return _reject('service-unavailable');
      }
      return await _finishVerification(operation, account);
    } catch (failure) {
      if (!_current(operation)) return false;
      _authenticationInProgress = false;
      final code = _failureCode(failure);
      if (code == 'session-expired' ||
          code == 'code-expired' ||
          code == 'invalid-verification-id') {
        _challenge = null;
      }
      _isBusy = false;
      return _reject(code);
    }
  }

  Future<bool> _finishVerification(int operation, PhoneAccount account) async {
    if (!_current(operation)) return false;
    _requestWatchdog?.cancel();
    _countdown?.cancel();
    _user = account;
    _challenge = null;
    _awaitingCode = false;
    _pendingPhone = null;
    _nextResendAt = null;
    _error = null;
    _isBusy = true;
    _authenticationInProgress = true;
    _notify();
    final name = _displayName;
    if (_intent == PhoneAuthIntent.signup && name != null) {
      try {
        await gateway.updateDisplayName(name);
        if (!_current(operation)) return false;
        _user =
            gateway.currentAccount ??
            PhoneAccount(
              uid: account.uid,
              phoneNumber: account.phoneNumber,
              displayName: name,
              isDemo: account.isDemo,
            );
      } catch (failure) {
        if (!_current(operation)) return false;
        _profileWarning = _failureCode(failure);
      }
    }
    if (!_current(operation)) return false;
    _authenticationInProgress = false;
    _isBusy = false;
    _notify();
    return true;
  }

  Future<bool> signOut() async {
    if (_disposed || _isBusy) return false;
    final operation = ++_operation;
    _stopPending();
    _isBusy = true;
    _error = null;
    _notify();
    try {
      await gateway.signOut();
      if (!_current(operation)) return false;
      _user = null;
      _displayName = null;
      _profileWarning = null;
      _isBusy = false;
      _notify();
      return true;
    } catch (failure) {
      if (!_current(operation)) return false;
      _user = gateway.currentAccount;
      _isBusy = false;
      return _reject(_failureCode(failure));
    }
  }

  void cancelVerification() {
    if (_disposed || _authenticationInProgress) return;
    ++_operation;
    _stopPending();
    _isBusy = false;
    _error = null;
    _notify();
  }

  void _stopPending() {
    gateway.cancelPending();
    _requestWatchdog?.cancel();
    _countdown?.cancel();
    final result = _requestResult;
    if (result != null && !result.isCompleted) result.complete(false);
    _requestResult = null;
    _challenge = null;
    _awaitingCode = false;
    _pendingPhone = null;
  }

  void clearError() {
    if (_disposed || _error == null) return;
    _error = null;
    _notify();
  }

  void _failRequest(int operation, String code) {
    if (!_current(operation) || _user != null) return;
    ++_operation;
    _requestWatchdog?.cancel();
    _authenticationInProgress = false;
    _isBusy = false;
    _error = code;
    final result = _requestResult;
    if (result != null && !result.isCompleted) result.complete(false);
    _notify();
  }

  void _startCountdown() {
    _countdown?.cancel();
    if (!enableCountdownTimer || resendSeconds == 0) return;
    var previous = resendSeconds;
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed || !awaitingCode || resendSeconds == 0) timer.cancel();
      if (!_disposed && previous != resendSeconds) {
        previous = resendSeconds;
        _notify();
      }
    });
  }

  bool _current(int operation) => !_disposed && operation == _operation;
  bool _reject(String code) {
    _error = code;
    _notify();
    return false;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    ++_operation;
    _stopPending();
    unawaited(_subscription.cancel());
    if (disposeGateway) gateway.dispose();
    super.dispose();
  }
}

String _failureCode(Object failure) =>
    failure is PhoneAuthFailure ? failure.code : 'unknown';

/// Explicit UI preview. It sends no SMS and establishes no remote identity.
class DemoPhoneAuthGateway implements PhoneAuthGateway {
  DemoPhoneAuthGateway({
    DateTime Function()? now,
    this.codeLifetime = const Duration(minutes: 5),
  }) : _now = now ?? DateTime.now {
    if (codeLifetime <= Duration.zero) {
      throw ArgumentError.value(codeLifetime, 'codeLifetime');
    }
  }

  static const testCode = '123456';
  final DateTime Function() _now;
  final Duration codeLifetime;
  final _accounts = StreamController<PhoneAccount?>.broadcast(sync: true);
  PhoneAccount? _account;
  PhoneChallenge? _challenge;
  DateTime? _expiresAt;
  int _sequence = 0;
  bool _disposed = false;

  @override
  bool get isDemo => true;
  @override
  PhoneAccount? get currentAccount => _account;
  @override
  Stream<PhoneAccount?> get accountChanges => _accounts.stream;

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
    if (_disposed) throw const PhoneAuthFailure('service-unavailable');
    _challenge = PhoneChallenge(id: 'demo-${++_sequence}', phoneNumber: phone);
    _expiresAt = _now().add(codeLifetime);
    onCodeSent(_challenge!);
  }

  @override
  Future<PhoneAccount> verifyCode(
    PhoneChallenge challenge,
    String code, {
    required PhoneAuthIntent intent,
  }) async {
    if (_disposed || _challenge?.id != challenge.id) {
      throw const PhoneAuthFailure('session-expired');
    }
    if (!_now().isBefore(_expiresAt!)) {
      _challenge = null;
      throw const PhoneAuthFailure('code-expired');
    }
    if (code != testCode) {
      throw const PhoneAuthFailure('invalid-verification-code');
    }
    _account = PhoneAccount(
      uid: 'local-demo',
      phoneNumber: challenge.phoneNumber,
      isDemo: true,
    );
    _challenge = null;
    _accounts.add(_account);
    return _account!;
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final previous = _account;
    if (_disposed || previous == null) {
      throw const PhoneAuthFailure('requires-recent-login');
    }
    _account = PhoneAccount(
      uid: previous.uid,
      phoneNumber: previous.phoneNumber,
      displayName: name,
      isDemo: true,
    );
    _accounts.add(_account);
  }

  @override
  Future<void> signOut() async {
    if (_disposed) throw const PhoneAuthFailure('service-unavailable');
    cancelPending();
    _account = null;
    _accounts.add(null);
  }

  @override
  void cancelPending() {
    _challenge = null;
    _expiresAt = null;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancelPending();
    unawaited(_accounts.close());
  }
}
