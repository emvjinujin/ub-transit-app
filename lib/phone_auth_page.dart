import 'package:flutter/cupertino.dart' show CupertinoNavigationBar;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'phone_auth.dart';
import 'phone_auth_hero.dart';
import 'travel_ui.dart';

class PhoneAuthPage extends StatefulWidget {
  const PhoneAuthPage({
    super.key,
    required this.controller,
    this.english = false,
    this.initialIntent = PhoneAuthIntent.login,
    this.onAuthenticated,
    this.onGuest,
  });

  final PhoneAuthController controller;
  final bool english;
  final PhoneAuthIntent initialIntent;
  final VoidCallback? onAuthenticated;
  final VoidCallback? onGuest;

  @override
  State<PhoneAuthPage> createState() => _PhoneAuthPageState();
}

class _PhoneAuthPageState extends State<PhoneAuthPage> {
  final _phoneForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  late PhoneAuthIntent _intent;
  bool _completionScheduled = false;

  PhoneAuthController get _auth => widget.controller;
  String _t(String mn, String en) => travelText(widget.english, mn, en);

  @override
  void initState() {
    super.initState();
    _intent = _auth.awaitingCode ? _auth.intent : widget.initialIntent;
    _phone.text = (_auth.pendingPhone ?? '').replaceFirst('+976', '');
    _name.text = _auth.displayName ?? '';
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  @override
  void didUpdateWidget(covariant PhoneAuthPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onAuthChanged);
      _auth.addListener(_onAuthChanged);
      _completionScheduled = false;
      _onAuthChanged();
    }
  }

  void _onAuthChanged() {
    if (_completionScheduled ||
        _auth.user == null ||
        _auth.isBusy ||
        widget.onAuthenticated == null) {
      return;
    }
    _completionScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _auth.user != null && !_auth.isBusy) {
        widget.onAuthenticated?.call();
      }
    });
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _phone.dispose();
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _chooseIntent(PhoneAuthIntent intent) {
    if (_auth.isBusy || _intent == intent) return;
    FocusScope.of(context).unfocus();
    _auth.cancelVerification();
    _code.clear();
    setState(() => _intent = intent);
  }

  Future<void> _requestCode() async {
    if (_auth.isBusy || !_phoneForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _code.clear();
    await _auth.requestCode(
      phone: _phone.text,
      intent: _intent,
      name: _intent == PhoneAuthIntent.signup ? _name.text : null,
    );
  }

  Future<void> _verify() async {
    if (_auth.isBusy || !_codeForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await _auth.verifyCode(_code.text);
  }

  Future<void> _resend() async {
    if (!_auth.canResend || _auth.isBusy) return;
    if (await _auth.resendCode()) _code.clear();
  }

  void _changePhone() {
    if (_auth.isBusy) return;
    _auth.cancelVerification();
    _code.clear();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _auth,
    builder: (context, _) {
      final awaitingCode = _auth.awaitingCode;
      final account = _auth.user;
      final isIos = Theme.of(context).platform == TargetPlatform.iOS;
      final canGoBackWithinFlow =
          account == null && (awaitingCode || _intent != widget.initialIntent);
      void goBackWithinFlow() {
        if (_auth.isBusy) return;
        if (awaitingCode) {
          _changePhone();
        } else {
          _chooseIntent(widget.initialIntent);
        }
      }

      return PopScope(
        canPop: !_auth.isBusy && !canGoBackWithinFlow,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop && _auth.user == null) {
            _auth.cancelVerification();
          } else if (!didPop && canGoBackWithinFlow) {
            goBackWithinFlow();
          }
        },
        child: Scaffold(
          backgroundColor: travelCream,
          appBar: _navigationBar(
            context,
            isIos: isIos,
            backWithinFlow: canGoBackWithinFlow ? goBackWithinFlow : null,
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.zero,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                PhoneAuthHero(
                  step: account != null
                      ? PhoneAuthHeroStep.complete
                      : awaitingCode
                      ? PhoneAuthHeroStep.verify
                      : _intent == PhoneAuthIntent.signup
                      ? PhoneAuthHeroStep.signup
                      : PhoneAuthHeroStep.login,
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _heading(awaitingCode, account != null),
                          const SizedBox(height: 18),
                          if (account != null)
                            _success(account)
                          else ...[
                            _AuthSurface(
                              raised: true,
                              child: awaitingCode
                                  ? _otpForm()
                                  : _phoneNumberForm(),
                            ),
                            if (_auth.error != null) ...[
                              const SizedBox(height: 14),
                              _AuthMessage(
                                text: phoneAuthErrorText(
                                  _auth.error!,
                                  widget.english,
                                ),
                                error: true,
                              ),
                            ],
                            const SizedBox(height: 16),
                            _auth.isDemo
                                ? _AuthMessage(
                                    text: _t(
                                      'Туршилтын горим · SMS илгээхгүй · Код ${DemoPhoneAuthGateway.testCode}',
                                      'Demo mode · No SMS is sent · Code ${DemoPhoneAuthGateway.testCode}',
                                    ),
                                  )
                                : _AuthMessage(
                                    icon: Icons.shield_outlined,
                                    text: _t(
                                      'Дугаараа SMS-ээр баталгаажуулна. Google таны дугаарыг спам, зүй бус хэрэглээнээс хамгаалахад ашиглана.',
                                      'Verify your phone by SMS. Google uses your number for spam and abuse prevention.',
                                    ),
                                  ),
                            if (!awaitingCode) ...[
                              const SizedBox(height: 10),
                              _switchIntentLink(),
                            ],
                            if (widget.onGuest != null) ...[
                              const SizedBox(height: 4),
                              TextButton(
                                onPressed: _auth.isBusy
                                    ? null
                                    : () {
                                        _auth.cancelVerification();
                                        widget.onGuest!();
                                      },
                                style: TextButton.styleFrom(
                                  foregroundColor: travelMuted,
                                ),
                                child: Text(
                                  _t(
                                    'Зочноор үргэлжлүүлэх',
                                    'Continue as guest',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  PreferredSizeWidget _navigationBar(
    BuildContext context, {
    required bool isIos,
    required VoidCallback? backWithinFlow,
  }) {
    const brand = Text(
      'UB Smart Transit',
      style: TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    );
    if (isIos) {
      final navigator = Navigator.of(context);
      final showBack = backWithinFlow != null || navigator.canPop();
      return CupertinoNavigationBar(
        middle: brand,
        leading: showBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                color: Colors.white,
                tooltip: _t('Буцах', 'Back'),
                onPressed: _auth.isBusy
                    ? null
                    : backWithinFlow ?? () => navigator.maybePop(),
              )
            : null,
        backgroundColor: PhoneAuthHero.topColor,
        brightness: Brightness.dark,
        border: null,
        automaticallyImplyLeading: false,
        automaticBackgroundVisibility: false,
        transitionBetweenRoutes: false,
      );
    }
    return AppBar(
      title: brand,
      leading: backWithinFlow == null
          ? null
          : BackButton(onPressed: backWithinFlow),
      backgroundColor: PhoneAuthHero.topColor,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      centerTitle: true,
    );
  }

  Widget _heading(bool awaitingCode, bool authenticated) {
    final title = authenticated
        ? _t('Тавтай морил', 'Welcome')
        : awaitingCode
        ? _t('Кодоо оруулна уу', 'Enter your code')
        : _intent == PhoneAuthIntent.signup
        ? _t('Бүртгэл үүсгэх', 'Create an account')
        : _t('Нэвтрэх', 'Sign in');
    final message = awaitingCode
        ? _auth.isDemo
              ? _t(
                  '${_auth.pendingPhone} дугаарын туршилтын кодыг оруулна уу.',
                  'Enter the demo code for ${_auth.pendingPhone}.',
                )
              : _t(
                  '${_auth.pendingPhone} дугаарт илгээсэн 6 оронтой кодыг оруулна уу.',
                  'Enter the six-digit code sent to ${_auth.pendingPhone}.',
                )
        : _intent == PhoneAuthIntent.signup
        ? _t(
            'Утасны дугаараа баталгаажуулаад бүртгэл үүсгээрэй.',
            'Verify your phone number to create an account.',
          )
        : _t(
            'Утасны дугаараа оруулаад нэвтрэх код аваарай.',
            'Enter your phone number to get a sign-in code.',
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: travelInk,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
        if (!authenticated) ...[
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              color: travelMuted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }

  Widget _switchIntentLink() {
    final isLogin = _intent == PhoneAuthIntent.login;
    final target = isLogin ? PhoneAuthIntent.signup : PhoneAuthIntent.login;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          isLogin
              ? _t('Бүртгэлгүй юу?', 'New here?')
              : _t('Бүртгэлтэй юу?', 'Already have an account?'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 14),
        ),
        TextButton(
          key: ValueKey(isLogin ? 'auth-signup' : 'auth-login'),
          onPressed: _auth.isBusy ? null : () => _chooseIntent(target),
          style: TextButton.styleFrom(foregroundColor: travelBlue),
          child: Text(
            isLogin ? _t('Бүртгүүлэх', 'Sign up') : _t('Нэвтрэх', 'Sign in'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _phoneNumberForm() => Form(
    key: _phoneForm,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const ValueKey('auth-phone'),
            controller: _phone,
            enabled: !_auth.isBusy,
            keyboardType: TextInputType.phone,
            textInputAction: _intent == PhoneAuthIntent.signup
                ? TextInputAction.next
                : TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+() \-]')),
              LengthLimitingTextInputFormatter(24),
            ],
            onChanged: (_) {
              if (_auth.error != null) _auth.clearError();
              setState(() {});
            },
            onFieldSubmitted: _intent == PhoneAuthIntent.login
                ? (_) => _requestCode()
                : null,
            decoration: InputDecoration(
              labelText: _t('Утасны дугаар', 'Phone number'),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              prefixText: _phone.text.trim().startsWith('+976')
                  ? null
                  : '+976  ',
              hintText: '9911 2233',
              prefixIcon: const Icon(Icons.phone_outlined),
              prefixStyle: const TextStyle(
                color: travelBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
            validator: (value) => normalizeMongolianPhone(value ?? '') == null
                ? _t(
                    'Монголын 8 оронтой дугаар оруулна уу.',
                    'Enter an eight-digit Mongolian phone number.',
                  )
                : null,
          ),
          if (_intent == PhoneAuthIntent.signup) ...[
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('auth-name'),
              controller: _name,
              enabled: !_auth.isBusy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _requestCode(),
              autofillHints: const [AutofillHints.nickname],
              maxLength: 40,
              decoration: InputDecoration(
                labelText: _t('Нэр (заавал биш)', 'Name (optional)'),
                counterText: '',
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.runes.length > 40 ||
                    RegExp(r'[\x00-\x1F\x7F-\x9F]').hasMatch(name)) {
                  return _t(
                    'Нэр 40 хүртэл тэмдэгт байна.',
                    'Use up to 40 characters for your name.',
                  );
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('auth-request-code'),
            onPressed: _auth.isBusy ? null : _requestCode,
            iconAlignment: IconAlignment.end,
            style: _primaryActionStyle,
            icon: _auth.isBusy
                ? const _AuthSpinner()
                : const Icon(Icons.arrow_forward_rounded, size: 20),
            label: Text(
              _t('Код авах', 'Get code'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _otpForm() => Form(
    key: _codeForm,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const ValueKey('auth-otp'),
            controller: _code,
            enabled: !_auth.isBusy,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: 7,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: InputDecoration(
              labelText: _t('6 оронтой код', 'Six-digit code'),
              hintText: '000000',
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            onChanged: (_) {
              if (_auth.error != null) _auth.clearError();
            },
            onFieldSubmitted: (_) => _verify(),
            validator: (value) => RegExp(r'^\d{6}$').hasMatch(value ?? '')
                ? null
                : _t(
                    '6 оронтой кодоо бүтнээр оруулна уу.',
                    'Enter all six digits.',
                  ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('auth-verify'),
            onPressed: _auth.isBusy ? null : _verify,
            style: _primaryActionStyle,
            icon: _auth.isBusy
                ? const _AuthSpinner()
                : const Icon(Icons.check_rounded, size: 20),
            label: Text(
              _t('Баталгаажуулах', 'Verify code'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const ValueKey('auth-resend'),
            onPressed: _auth.canResend && !_auth.isBusy ? _resend : null,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              _auth.canResend
                  ? _t('Код дахин авах', 'Resend code')
                  : _t(
                      '${_auth.resendSeconds} сек дараа дахин авна',
                      'Resend in ${_auth.resendSeconds}s',
                    ),
            ),
          ),
          TextButton(
            onPressed: _auth.isBusy ? null : _changePhone,
            child: Text(_t('Дугаараа өөрчлөх', 'Change phone number')),
          ),
        ],
      ),
    ),
  );

  Widget _success(PhoneAccount account) => _AuthSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF16845B),
          size: 48,
        ),
        const SizedBox(height: 14),
        Text(
          account.isDemo
              ? _t('Туршилтын нэвтрэлт амжилттай', 'Demo sign-in complete')
              : _t('Утасны дугаар баталгаажлаа', 'Phone number verified'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
        ),
        const SizedBox(height: 8),
        Text(account.phoneNumber, textAlign: TextAlign.center),
        if (_auth.profileWarning != null) ...[
          const SizedBox(height: 12),
          Text(
            _t(
              'Нэвтэрсэн боловч нэрийг синк хийж чадсангүй. Профайлаас дахин оролдоорой.',
              'You are signed in. Your name could not sync; try again from Profile.',
            ),
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: travelMuted,
            ),
          ),
        ],
        if (widget.onAuthenticated == null &&
            Navigator.of(context).canPop()) ...[
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(_t('Үргэлжлүүлэх', 'Continue')),
          ),
        ],
      ],
    ),
  );
}

final _primaryActionStyle = FilledButton.styleFrom(
  backgroundColor: travelBlue,
  foregroundColor: Colors.white,
  minimumSize: const Size(0, 52),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
);

class PhoneAccountPanel extends StatelessWidget {
  const PhoneAccountPanel({
    super.key,
    required this.controller,
    required this.english,
  });

  final PhoneAuthController controller;
  final bool english;
  String _t(String mn, String en) => travelText(english, mn, en);

  void _open(BuildContext context, PhoneAuthIntent intent) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pageContext) => PhoneAuthPage(
          controller: controller,
          english: english,
          initialIntent: intent,
          onAuthenticated: () => Navigator.of(pageContext).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final account = controller.user;
      return _AuthSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.phone_android_rounded, color: travelBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _t('Утасны бүртгэл', 'Phone account'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (account == null) ...[
              Text(
                _t(
                  'Утасны дугаараар нэвтрэх эсвэл бүртгэл үүсгэнэ.',
                  'Sign in or create an account with your phone number.',
                ),
                style: const TextStyle(
                  color: travelMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: controller.isBusy
                    ? null
                    : () => _open(context, PhoneAuthIntent.login),
                child: Text(_t('Нэвтрэх', 'Sign in')),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: controller.isBusy
                    ? null
                    : () => _open(context, PhoneAuthIntent.signup),
                child: Text(_t('Бүртгүүлэх', 'Sign up')),
              ),
            ] else ...[
              if (account.displayName?.isNotEmpty == true) ...[
                Text(
                  account.displayName!,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(
                account.phoneNumber,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                account.isDemo
                    ? _t('Туршилтын бүртгэл', 'Demo account')
                    : _t('Баталгаажсан дугаар', 'Verified phone'),
                style: const TextStyle(color: travelMuted, fontSize: 13),
              ),
              if (controller.profileWarning != null) ...[
                const SizedBox(height: 10),
                Text(
                  _t(
                    'Нэвтэрсэн боловч нэрийг серверт хадгалж чадсангүй.',
                    'You are signed in, but your name could not be saved to the server.',
                  ),
                  style: const TextStyle(color: travelMuted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: controller.isBusy
                    ? null
                    : () => controller.signOut(),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(_t('Гарах', 'Sign out')),
              ),
            ],
            if (controller.error != null) ...[
              const SizedBox(height: 10),
              Text(
                phoneAuthErrorText(controller.error!, english),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _AuthSurface extends StatelessWidget {
  const _AuthSurface({required this.child, this.raised = false});
  final Widget child;
  final bool raised;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: travelBorder),
      boxShadow: raised
          ? const [
              BoxShadow(
                color: Color(0x1015224A),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ]
          : null,
    ),
    child: child,
  );
}

class _AuthMessage extends StatelessWidget {
  const _AuthMessage({
    required this.text,
    this.error = false,
    this.icon = Icons.science_outlined,
  });
  final String text;
  final bool error;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: error ? Theme.of(context).colorScheme.errorContainer : travelLime,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline_rounded : icon,
          size: 19,
          color: error
              ? Theme.of(context).colorScheme.onErrorContainer
              : travelBlue,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: error
                  ? Theme.of(context).colorScheme.onErrorContainer
                  : travelInk,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AuthSpinner extends StatelessWidget {
  const _AuthSpinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
  );
}

String phoneAuthErrorText(String code, bool english) {
  code = switch (code) {
    'invalid-code' => 'invalid-verification-code',
    'network' => 'network-request-failed',
    'configuration' || 'unsupported-platform' => 'service-unavailable',
    'phone-already-in-use' => 'credential-already-in-use',
    _ => code,
  };
  final messages = <String, (String, String)>{
    'invalid-phone-number': (
      'Монголын 8 оронтой дугаар оруулна уу.',
      'Enter an eight-digit Mongolian phone number.',
    ),
    'invalid-name': (
      'Нэр 40 хүртэл тэмдэгт байна.',
      'Use up to 40 characters for your name.',
    ),
    'invalid-verification-code': (
      'Код буруу байна. SMS эсвэл туршилтын кодоо шалгаад дахин оруулна уу.',
      'The code is incorrect. Check your SMS or demo code and try again.',
    ),
    'session-expired': (
      'Кодын хугацаа дууссан. Шинэ код аваарай.',
      'This code has expired. Request a new code.',
    ),
    'code-expired': (
      'Кодын хугацаа дууссан. Шинэ код аваарай.',
      'This code has expired. Request a new code.',
    ),
    'missing-verification': (
      'Эхлээд утасны дугаараараа код аваарай.',
      'Request a code for your phone number first.',
    ),
    'resend-too-soon': (
      'Дахин код авах хүртэл түр хүлээнэ үү.',
      'Wait before requesting another code.',
    ),
    'too-many-requests': (
      'Олон удаа оролдсон байна. Түр хүлээгээд дахин оролдоорой.',
      'There have been too many attempts. Wait and try again.',
    ),
    'quota-exceeded': (
      'SMS үйлчилгээний хязгаарт хүрсэн байна. Дараа дахин оролдоорой.',
      'The SMS service limit has been reached. Please try later.',
    ),
    'network-request-failed': (
      'Холболтоо шалгаад дахин оролдоорой.',
      'Check your connection and try again.',
    ),
    'request-timeout': (
      'Код авах хугацаа хэтэрлээ. Холболтоо шалгаад дахин оролдоорой.',
      'The code request timed out. Check your connection and try again.',
    ),
    'operation-not-allowed': (
      'Утсаар нэвтрэх үйлчилгээг тохируулах шаардлагатай байна.',
      'Phone sign-in needs to be enabled for this app.',
    ),
    'service-unavailable': (
      'Нэвтрэх үйлчилгээ одоогоор холбогдоогүй байна.',
      'The sign-in service is not connected yet.',
    ),
    'captcha-check-failed': (
      'Аюулгүй байдлын шалгалтыг дуусгаад дахин оролдоорой.',
      'Complete the security check and try again.',
    ),
    'invalid-app-credential': (
      'Энэ төхөөрөмжийн нэвтрэх тохиргоог шалгах шаардлагатай байна.',
      'Phone sign-in configuration needs to be checked for this device.',
    ),
    'unauthorized-domain': (
      'Энэ веб хаягт нэвтрэх тохиргоо хийгдээгүй байна.',
      'Phone sign-in is not configured for this website address.',
    ),
    'credential-already-in-use': (
      'Энэ дугаар бүртгэлтэй байна. Нэвтрэх хэсгээс үргэлжлүүлээрэй.',
      'This phone number already has an account. Continue from Sign in.',
    ),
    'phone-number-already-exists': (
      'Энэ дугаар бүртгэлтэй байна. Нэвтрэх хэсгээс үргэлжлүүлээрэй.',
      'This phone number already has an account. Continue from Sign in.',
    ),
  };
  final message = messages[code];
  return travelText(
    english,
    message?.$1 ?? 'Үйлдлийг дуусгаж чадсангүй. Дахин оролдоорой.',
    message?.$2 ?? 'The action could not be completed. Please try again.',
  );
}
