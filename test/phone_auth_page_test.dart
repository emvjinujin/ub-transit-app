import 'package:flutter/cupertino.dart' show CupertinoNavigationBar;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ub_transit_app/phone_auth.dart';
import 'package:ub_transit_app/phone_auth_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('invalid phone input never requests an OTP', (tester) async {
    _sizePhone(tester);
    final gateway = _RecordingDemoGateway();
    final controller = _controller(gateway);
    await tester.pumpWidget(_app(controller));

    await tester.enterText(find.byKey(const ValueKey('auth-phone')), '9911');
    await _tapVisible(tester, find.byKey(const ValueKey('auth-request-code')));

    expect(
      find.text('Enter an eight-digit Mongolian phone number.'),
      findsOneWidget,
    );
    expect(gateway.sentCodes, 0);
    expect(controller.awaitingCode, isFalse);
    expect(controller.pendingPhone, isNull);
    expect(controller.user, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a corrected OTP completes sign-in once', (tester) async {
    _sizePhone(tester);
    final gateway = _RecordingDemoGateway();
    final controller = _controller(gateway);
    var completions = 0;
    void completed() => completions++;
    await tester.pumpWidget(_app(controller, onAuthenticated: completed));

    await tester.enterText(
      find.byKey(const ValueKey('auth-phone')),
      '9911 2233',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('auth-request-code')));
    expect(gateway.sentCodes, 1);
    expect(controller.pendingPhone, '+97699112233');
    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);
    expect(
      find.text('Demo mode · No SMS is sent · Code 123456'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const ValueKey('auth-otp')), '000000');
    await _tapVisible(tester, find.byKey(const ValueKey('auth-verify')));
    expect(
      find.text(
        'The code is incorrect. Check your SMS or demo code and try again.',
      ),
      findsOneWidget,
    );
    expect(controller.user, isNull);
    expect(completions, 0);
    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('auth-otp')), '123456');
    await _tapVisible(tester, find.byKey(const ValueKey('auth-verify')));
    expect(controller.user?.phoneNumber, '+97699112233');
    expect(controller.user?.isDemo, isTrue);
    expect(find.text('Demo sign-in complete'), findsOneWidget);
    expect(completions, 1);

    // Provider account notifications and a parent rebuild must not complete
    // the same screen twice.
    await tester.pumpWidget(_app(controller, onAuthenticated: completed));
    await tester.pumpAndSettle();
    expect(completions, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'iOS signup and its back action preserve the entered phone number',
    (tester) async {
      _sizePhone(tester);
      final gateway = _RecordingDemoGateway();
      final controller = _controller(gateway);
      await tester.pumpWidget(_app(controller));
      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      final phone = find.byKey(const ValueKey('auth-phone'));
      final name = find.byKey(const ValueKey('auth-name'));
      await tester.enterText(phone, '99112233');

      await _tapVisible(tester, find.byKey(const ValueKey('auth-signup')));
      expect(find.text('Create an account'), findsOneWidget);
      expect(name, findsOneWidget);
      expect(find.byKey(const ValueKey('auth-login')), findsOneWidget);

      await _tapVisible(tester, find.byTooltip('Back'));
      expect(name, findsNothing);
      expect(find.byKey(const ValueKey('auth-signup')), findsOneWidget);
      expect(tester.widget<TextFormField>(phone).controller?.text, '99112233');
      expect(gateway.sentCodes, 0);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('signup saves the entered nickname after OTP verification', (
    tester,
  ) async {
    _sizePhone(tester);
    final gateway = _RecordingDemoGateway();
    final controller = _controller(gateway);
    await tester.pumpWidget(_app(controller));

    expect(find.byKey(const ValueKey('auth-name')), findsNothing);
    await _tapVisible(tester, find.byKey(const ValueKey('auth-signup')));
    await tester.enterText(find.byKey(const ValueKey('auth-name')), 'Номин');
    await tester.enterText(
      find.byKey(const ValueKey('auth-phone')),
      '+97699112233',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('auth-request-code')));
    expect(controller.intent, PhoneAuthIntent.signup);
    expect(controller.displayName, 'Номин');
    await tester.enterText(find.byKey(const ValueKey('auth-otp')), '123456');
    await _tapVisible(tester, find.byKey(const ValueKey('auth-verify')));

    expect(controller.user?.displayName, 'Номин');
    expect(gateway.currentAccount?.displayName, 'Номин');
    expect(controller.profileWarning, isNull);
    expect(find.text('Demo sign-in complete'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('signup and OTP remain usable at 320px with larger text', (
    tester,
  ) async {
    _sizePhone(tester, width: 320, height: 720);
    final controller = _controller(DemoPhoneAuthGateway());
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: PhoneAuthPage(
          controller: controller,
          initialIntent: PhoneAuthIntent.signup,
          onGuest: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const ValueKey('auth-name')), 'Номин');
    await tester.enterText(
      find.byKey(const ValueKey('auth-phone')),
      '99112233',
    );
    await _tapVisible(tester, find.byKey(const ValueKey('auth-request-code')));
    expect(find.byKey(const ValueKey('auth-otp')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const ValueKey('auth-otp')), '123456');
    await _tapVisible(tester, find.byKey(const ValueKey('auth-verify')));
    expect(controller.user?.phoneNumber, '+97699112233');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

void _sizePhone(
  WidgetTester tester, {
  double width = 430,
  double height = 932,
}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

PhoneAuthController _controller(PhoneAuthGateway gateway) {
  final controller = PhoneAuthController(
    gateway: gateway,
    enableCountdownTimer: false,
  );
  addTearDown(controller.dispose);
  return controller;
}

Widget _app(PhoneAuthController controller, {VoidCallback? onAuthenticated}) =>
    MaterialApp(
      home: PhoneAuthPage(
        controller: controller,
        english: true,
        onAuthenticated: onAuthenticated,
      ),
    );

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

class _RecordingDemoGateway extends DemoPhoneAuthGateway {
  int sentCodes = 0;

  @override
  Future<void> requestCode(
    String phone, {
    required PhoneAuthIntent intent,
    bool resend = false,
    required void Function(PhoneChallenge) onCodeSent,
    required void Function(PhoneAccount) onVerified,
    required void Function(PhoneAuthFailure) onFailure,
    void Function()? onVerificationStarted,
  }) {
    sentCodes++;
    return super.requestCode(
      phone,
      intent: intent,
      resend: resend,
      onCodeSent: onCodeSent,
      onVerified: onVerified,
      onFailure: onFailure,
      onVerificationStarted: onVerificationStarted,
    );
  }
}
