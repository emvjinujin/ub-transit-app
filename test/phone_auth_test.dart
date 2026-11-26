import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ub_transit_app/phone_auth.dart';

void main() {
  group('Mongolian phone input', () {
    test('local and international input normalize to one provider number', () {
      for (final input in [
        '99112233',
        ' 99 11-22-33 ',
        '+97699112233',
        '+976 (9911) 2233',
      ]) {
        expect(normalizeMongolianPhone(input), '+97699112233');
      }
    });

    test('malformed, foreign and pasted control characters are rejected', () {
      for (final input in [
        '',
        '9911223',
        '991122333',
        '+199112233',
        '97699112233',
        '00000000',
        '99ab2233',
        '99112233\n',
        '9911\t2233',
        '++97699112233',
      ]) {
        expect(normalizeMongolianPhone(input), isNull, reason: input);
      }
    });
  });

  test(
    'input validation does not request a code or create a challenge',
    () async {
      final gateway = _Gateway();
      final controller = _controller(gateway);
      expect(
        await controller.requestCode(
          phone: 'abc',
          intent: PhoneAuthIntent.login,
        ),
        isFalse,
      );
      expect(controller.error, 'invalid-phone-number');
      expect(
        await controller.requestCode(
          phone: '99112233',
          intent: PhoneAuthIntent.signup,
          name: 'Nomin\nPrivate',
        ),
        isFalse,
      );
      expect(controller.error, 'invalid-name');
      expect(gateway.attempts, isEmpty);
      expect(controller.awaitingCode, isFalse);
    },
  );

  test(
    'request completion waits for a provider result and blocks duplicates',
    () async {
      final gateway = _Gateway(autoSend: false);
      final controller = _controller(gateway);
      final pending = controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      expect(controller.isBusy, isTrue);
      expect(controller.awaitingCode, isFalse);
      expect(
        await controller.requestCode(
          phone: '88112233',
          intent: PhoneAuthIntent.login,
        ),
        isFalse,
      );
      expect(gateway.attempts, hasLength(1));
      gateway.sendCode(0);
      expect(await pending, isTrue);
      expect(controller.isBusy, isFalse);
      expect(controller.awaitingCode, isTrue);
      expect(controller.pendingPhone, '+97699112233');
    },
  );

  test(
    'wrong code retains the challenge and a corrected code signs in',
    () async {
      final controller = _controller(DemoPhoneAuthGateway());
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      expect(await controller.verifyCode('000000'), isFalse);
      expect(controller.error, 'invalid-verification-code');
      expect(controller.awaitingCode, isTrue);
      expect(controller.user, isNull);
      expect(
        await controller.verifyCode(DemoPhoneAuthGateway.testCode),
        isTrue,
      );
      expect(controller.user?.phoneNumber, '+97699112233');
      expect(controller.user?.isDemo, isTrue);
      expect(controller.isDemo, isTrue);
      expect(controller.awaitingCode, isFalse);
      expect(controller.pendingPhone, isNull);
    },
  );

  test('OTP shape validation never calls the provider verifier', () async {
    final gateway = _Gateway();
    final controller = _controller(gateway);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    for (final code in ['12345', '1234567', '12a456', '123 456', '123456\n']) {
      expect(await controller.verifyCode(code), isFalse);
      expect(controller.error, 'invalid-verification-code');
    }
    expect(gateway.verifyCalls, 0);
    expect(controller.awaitingCode, isTrue);
  });

  test('cooldown blocks repeat requests and permits a timed resend', () async {
    var now = DateTime.utc(2026, 11, 26, 12);
    final gateway = _Gateway();
    final controller = _controller(gateway, now: () => now);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    expect(controller.resendSeconds, 60);
    expect(controller.canResend, isFalse);
    expect(await controller.resendCode(), isFalse);
    expect(controller.error, 'resend-too-soon');
    now = now.add(const Duration(seconds: 59, milliseconds: 500));
    expect(controller.resendSeconds, 1);
    expect(await controller.resendCode(), isFalse);
    now = now.add(const Duration(milliseconds: 500));
    expect(controller.canResend, isTrue);
    expect(await controller.resendCode(), isTrue);
    expect(gateway.attempts, hasLength(2));
    expect(gateway.attempts.last.resend, isTrue);
    expect(controller.resendSeconds, 60);
  });

  test('editing a phone does not bypass its recent-send cooldown', () async {
    final gateway = _Gateway();
    final controller = _controller(gateway);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    controller.cancelVerification();
    expect(
      await controller.requestCode(
        phone: '+976 9911 2233',
        intent: PhoneAuthIntent.login,
      ),
      isFalse,
    );
    expect(gateway.attempts, hasLength(1));
    expect(controller.error, 'resend-too-soon');
    expect(
      await controller.requestCode(
        phone: '88112233',
        intent: PhoneAuthIntent.login,
      ),
      isTrue,
    );
  });

  test('cancelled callbacks cannot replace a later phone challenge', () async {
    final gateway = _Gateway(autoSend: false);
    final controller = _controller(gateway);
    final old = controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    controller.cancelVerification();
    expect(await old, isFalse);
    final current = controller.requestCode(
      phone: '88112233',
      intent: PhoneAuthIntent.login,
    );
    gateway.sendCode(0);
    gateway.attempts[0].onVerified(
      const PhoneAccount(uid: 'old', phoneNumber: '+97699112233'),
    );
    gateway.attempts[0].onFailure(const PhoneAuthFailure('quota-exceeded'));
    expect(controller.isBusy, isTrue);
    expect(controller.user, isNull);
    expect(controller.pendingPhone, '+97688112233');
    gateway.sendCode(1);
    expect(await current, isTrue);
    expect(controller.error, isNull);
    expect(controller.awaitingCode, isTrue);
  });

  test('failed request invalidates its late success callback', () async {
    final gateway = _Gateway(autoSend: false);
    final controller = _controller(gateway);
    final pending = controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    gateway.attempts.single.onFailure(
      const PhoneAuthFailure('network-request-failed'),
    );
    expect(await pending, isFalse);
    gateway.sendCode(0);
    expect(controller.awaitingCode, isFalse);
    expect(controller.user, isNull);
    expect(controller.isBusy, isFalse);
    expect(controller.error, 'network-request-failed');
  });

  test(
    'verification failures preserve retry state and block concurrent submits',
    () async {
      final gateway = _Gateway();
      final controller = _controller(gateway);
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      gateway.verification = Completer<PhoneAccount>();
      final pending = controller.verifyCode('123456');
      expect(controller.isBusy, isTrue);
      expect(await controller.verifyCode('123456'), isFalse);
      expect(gateway.verifyCalls, 1);
      gateway.verification!.completeError(
        const PhoneAuthFailure('network-request-failed'),
      );
      expect(await pending, isFalse);
      expect(controller.isBusy, isFalse);
      expect(controller.awaitingCode, isTrue);
      expect(controller.error, 'network-request-failed');
    },
  );

  test(
    'expired demo code requires resend before verification can finish',
    () async {
      var now = DateTime.utc(2026, 11, 26, 12);
      final gateway = DemoPhoneAuthGateway(now: () => now);
      final controller = _controller(gateway, now: () => now);
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      now = now.add(const Duration(minutes: 5));
      expect(await controller.verifyCode('123456'), isFalse);
      expect(controller.error, 'code-expired');
      expect(controller.user, isNull);
      expect(controller.canResend, isTrue);
      expect(await controller.verifyCode('123456'), isFalse);
      expect(controller.error, 'session-expired');
      expect(await controller.resendCode(), isTrue);
      expect(await controller.verifyCode('123456'), isTrue);
    },
  );

  test('signup updates the nickname only after code verification', () async {
    final gateway = _Gateway();
    final controller = _controller(gateway);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.signup,
      name: '  Номин  ',
    );
    expect(gateway.savedNames, isEmpty);
    expect(controller.displayName, 'Номин');
    expect(await controller.verifyCode('123456'), isTrue);
    expect(gateway.savedNames, ['Номин']);
    expect(controller.user?.displayName, 'Номин');
    expect(controller.profileWarning, isNull);
  });

  test(
    'nickname failure keeps the authenticated account with a warning',
    () async {
      final gateway = _Gateway()
        ..profileFailure = const PhoneAuthFailure('network-request-failed');
      final controller = _controller(gateway);
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.signup,
        name: 'Номин',
      );
      expect(await controller.verifyCode('123456'), isTrue);
      expect(controller.user?.uid, 'verified-user');
      expect(controller.profileWarning, 'network-request-failed');
      expect(controller.isBusy, isFalse);
      expect(controller.error, isNull);
    },
  );

  test(
    'automatic native verification completes once and updates signup name',
    () async {
      final gateway = _Gateway(autoSend: false);
      final controller = _controller(gateway);
      final pending = controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.signup,
        name: 'Номин',
      );
      const account = PhoneAccount(
        uid: 'automatic-user',
        phoneNumber: '+97699112233',
      );
      gateway.account = account;
      gateway.attempts.single.onVerified(account);
      gateway.attempts.single.onVerified(account);
      expect(await pending, isTrue);
      expect(gateway.savedNames, ['Номин']);
      expect(controller.user?.uid, 'automatic-user');
      expect(controller.awaitingCode, isFalse);
      expect(controller.isBusy, isFalse);
    },
  );

  test(
    'automatic authentication after SMS blocks phone changes until completion',
    () async {
      final gateway = _Gateway();
      final controller = _controller(gateway);
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      final attempt = gateway.attempts.single;
      attempt.onVerificationStarted?.call();
      expect(controller.isBusy, isTrue);
      controller.cancelVerification();
      expect(gateway.cancelCalls, 0);
      expect(controller.pendingPhone, '+97699112233');
      expect(
        await controller.requestCode(
          phone: '88112233',
          intent: PhoneAuthIntent.login,
        ),
        isFalse,
      );
      expect(await controller.verifyCode('123456'), isFalse);
      expect(gateway.verifyCalls, 0);
      const account = PhoneAccount(
        uid: 'automatic-user',
        phoneNumber: '+97699112233',
      );
      // Firebase can publish the account before its completion callback.
      gateway.account = account;
      gateway.accounts.add(account);
      expect(controller.isBusy, isTrue);
      controller.cancelVerification();
      expect(gateway.cancelCalls, 0);
      attempt.onVerified(account);
      await Future<void>.value();
      expect(controller.isBusy, isFalse);
      expect(controller.user?.uid, 'automatic-user');
      expect(controller.pendingPhone, isNull);
    },
  );

  testWidgets('automatic authentication cancels the SMS request watchdog', (
    tester,
  ) async {
    final gateway = _Gateway(autoSend: false);
    final controller = PhoneAuthController(
      gateway: gateway,
      requestTimeout: const Duration(milliseconds: 10),
      enableCountdownTimer: false,
    );
    addTearDown(controller.dispose);
    final pending = controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    final attempt = gateway.attempts.single;
    attempt.onVerificationStarted?.call();
    await tester.pump(const Duration(seconds: 1));
    expect(controller.isBusy, isTrue);
    expect(controller.error, isNull);
    expect(gateway.cancelCalls, 0);
    // A late codeSent callback cannot unlock an active SDK sign-in.
    gateway.sendCode(0);
    expect(await pending, isTrue);
    expect(controller.isBusy, isTrue);
    controller.cancelVerification();
    expect(gateway.cancelCalls, 0);
    const account = PhoneAccount(
      uid: 'automatic-user',
      phoneNumber: '+97699112233',
    );
    gateway.account = account;
    attempt.onVerified(account);
    await tester.pump();
    expect(controller.isBusy, isFalse);
    expect(controller.user?.uid, 'automatic-user');
  });

  test('automatic authentication failure unlocks cancellation', () async {
    final gateway = _Gateway();
    final controller = _controller(gateway);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    gateway.attempts.single.onVerificationStarted?.call();
    gateway.attempts.single.onFailure(const PhoneAuthFailure('network'));
    expect(controller.isBusy, isFalse);
    expect(controller.error, 'network');
    controller.cancelVerification();
    expect(gateway.cancelCalls, 1);
    expect(controller.pendingPhone, isNull);
    expect(
      await controller.requestCode(
        phone: '88112233',
        intent: PhoneAuthIntent.login,
      ),
      isTrue,
    );
  });

  test('manual authentication cannot be abandoned mid SDK mutation', () async {
    final gateway = _Gateway();
    final controller = _controller(gateway);
    await controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    gateway.verification = Completer<PhoneAccount>();
    final pending = controller.verifyCode('123456');
    controller.cancelVerification();
    expect(gateway.cancelCalls, 0);
    expect(controller.isBusy, isTrue);
    gateway.verification!.complete(
      const PhoneAccount(uid: 'verified-user', phoneNumber: '+97699112233'),
    );
    expect(await pending, isTrue);
    expect(controller.user?.uid, 'verified-user');
    expect(controller.isBusy, isFalse);
  });

  test('failed resend keeps the original challenge available', () async {
    var now = DateTime.utc(2026, 11, 26, 12);
    final gateway = _Gateway(autoSend: false);
    final controller = _controller(gateway, now: () => now);
    final initial = controller.requestCode(
      phone: '99112233',
      intent: PhoneAuthIntent.login,
    );
    gateway.sendCode(0);
    expect(await initial, isTrue);
    now = now.add(const Duration(minutes: 1));
    final resend = controller.resendCode();
    gateway.attempts.last.onFailure(const PhoneAuthFailure('network'));
    expect(await resend, isFalse);
    expect(await controller.verifyCode('123456'), isTrue);
    expect(gateway.verifiedChallenges.single.id, 'challenge-0');
  });

  test(
    'failed signout reports failure and retains provider account state',
    () async {
      final gateway = _Gateway();
      final controller = _controller(gateway);
      await controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      await controller.verifyCode('123456');
      gateway.signOutFailure = const PhoneAuthFailure('network-request-failed');
      expect(await controller.signOut(), isFalse);
      expect(controller.user?.uid, 'verified-user');
      expect(controller.error, 'network-request-failed');
      gateway.signOutFailure = null;
      expect(await controller.signOut(), isTrue);
      expect(controller.user, isNull);
      expect(controller.awaitingCode, isFalse);
    },
  );

  test('a signed-in controller does not start an unanswered request', () async {
    final gateway = _Gateway()
      ..account = const PhoneAccount(
        uid: 'existing',
        phoneNumber: '+97699112233',
      );
    final controller = _controller(gateway);
    expect(
      await controller.requestCode(
        phone: '88112233',
        intent: PhoneAuthIntent.login,
      ),
      isFalse,
    );
    expect(controller.error, 'already-authenticated');
    expect(gateway.attempts, isEmpty);
  });

  test(
    'disposing resolves outstanding request and ignores provider callbacks',
    () async {
      final gateway = _Gateway(autoSend: false);
      gateway.requestSetup = Completer<void>();
      final controller = PhoneAuthController(
        gateway: gateway,
        enableCountdownTimer: false,
      );
      final pending = controller.requestCode(
        phone: '99112233',
        intent: PhoneAuthIntent.login,
      );
      controller.dispose();
      expect(await pending, isFalse);
      expect(() => gateway.sendCode(0), returnsNormally);
      expect(await controller.verifyCode('123456'), isFalse);
    },
  );
}

PhoneAuthController _controller(
  PhoneAuthGateway gateway, {
  DateTime Function()? now,
}) {
  final controller = PhoneAuthController(
    gateway: gateway,
    now: now,
    enableCountdownTimer: false,
  );
  addTearDown(controller.dispose);
  return controller;
}

class _Attempt {
  const _Attempt({
    required this.phone,
    required this.resend,
    required this.onCodeSent,
    required this.onVerified,
    required this.onFailure,
    this.onVerificationStarted,
  });
  final String phone;
  final bool resend;
  final void Function(PhoneChallenge) onCodeSent;
  final void Function(PhoneAccount) onVerified;
  final void Function(PhoneAuthFailure) onFailure;
  final void Function()? onVerificationStarted;
}

class _Gateway implements PhoneAuthGateway {
  _Gateway({this.autoSend = true});
  final bool autoSend;
  final attempts = <_Attempt>[];
  final savedNames = <String>[];
  final verifiedChallenges = <PhoneChallenge>[];
  final accounts = StreamController<PhoneAccount?>.broadcast(sync: true);
  PhoneAccount? account;
  Completer<PhoneAccount>? verification;
  Completer<void>? requestSetup;
  PhoneAuthFailure? profileFailure;
  PhoneAuthFailure? signOutFailure;
  int verifyCalls = 0;
  int cancelCalls = 0;

  @override
  bool get isDemo => false;
  @override
  PhoneAccount? get currentAccount => account;
  @override
  Stream<PhoneAccount?> get accountChanges => accounts.stream;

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
    attempts.add(
      _Attempt(
        phone: phone,
        resend: resend,
        onCodeSent: onCodeSent,
        onVerified: onVerified,
        onFailure: onFailure,
        onVerificationStarted: onVerificationStarted,
      ),
    );
    if (autoSend) sendCode(attempts.length - 1);
    await requestSetup?.future;
  }

  void sendCode(int index) => attempts[index].onCodeSent(
    PhoneChallenge(id: 'challenge-$index', phoneNumber: attempts[index].phone),
  );

  @override
  Future<PhoneAccount> verifyCode(
    PhoneChallenge challenge,
    String code, {
    required PhoneAuthIntent intent,
  }) async {
    verifyCalls++;
    verifiedChallenges.add(challenge);
    account = verification == null
        ? PhoneAccount(uid: 'verified-user', phoneNumber: challenge.phoneNumber)
        : await verification!.future;
    accounts.add(account);
    return account!;
  }

  @override
  Future<void> updateDisplayName(String name) async {
    if (profileFailure != null) throw profileFailure!;
    savedNames.add(name);
    account = PhoneAccount(
      uid: account!.uid,
      phoneNumber: account!.phoneNumber,
      displayName: name,
    );
    accounts.add(account);
  }

  @override
  Future<void> signOut() async {
    if (signOutFailure != null) throw signOutFailure!;
    account = null;
    accounts.add(null);
  }

  @override
  void cancelPending() => cancelCalls++;

  @override
  void dispose() => unawaited(accounts.close());
}
