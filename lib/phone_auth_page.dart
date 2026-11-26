import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'phone_auth.dart';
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
      return PopScope(
        canPop: !_auth.isBusy,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop && _auth.user == null) _auth.cancelVerification();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              'UB Smart Transit',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    _heading(awaitingCode, account != null),
                    const SizedBox(height: 24),
                    if (account != null)
                      _success(account)
                    else ...[
                      if (!awaitingCode) ...[
                        _intentSelector(),
                        const SizedBox(height: 20),
                      ],
                      _AuthSurface(
                        child: awaitingCode ? _otpForm() : _phoneNumberForm(),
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
                          : Text(
                              _t(
                                'Дугаараа үргэлжлүүлэн оруулснаар Firebase-аар SMS баталгаажуулалт хийнэ. Таны дугаарыг Google спам, зүй бус хэрэглээнээс хамгаалахад ашиглана.',
                                'Continuing uses Firebase SMS verification. Google uses your phone number for spam and abuse prevention.',
                              ),
                              style: const TextStyle(
                                color: travelMuted,
                                fontSize: 12,
                                height: 1.6,
                              ),
                            ),
                      if (widget.onGuest != null) ...[
                        const SizedBox(height: 18),
                        TextButton(
                          onPressed: _auth.isBusy
                              ? null
                              : () {
                                  _auth.cancelVerification();
                                  widget.onGuest!();
                                },
                          child: Text(
                            _t('Зочноор үргэлжлүүлэх', 'Continue as guest'),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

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
        : _t(
            'Утасны дугаараараа аяллаа үргэлжлүүлээрэй.',
            'Continue your journey with your phone number.',
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: travelInk,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            awaitingCode ? Icons.sms_outlined : Icons.directions_bus_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
            height: 1.2,
          ),
        ),
        if (!authenticated) ...[
          const SizedBox(height: 9),
          Text(
            message,
            style: const TextStyle(
              color: travelMuted,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }

  Widget _intentSelector() => SegmentedButton<PhoneAuthIntent>(
    showSelectedIcon: false,
    segments: [
      ButtonSegment(
        value: PhoneAuthIntent.login,
        label: Text(
          _t('Нэвтрэх', 'Sign in'),
          key: const ValueKey('auth-login'),
        ),
      ),
      ButtonSegment(
        value: PhoneAuthIntent.signup,
        label: Text(
          _t('Бүртгүүлэх', 'Sign up'),
          key: const ValueKey('auth-signup'),
        ),
      ),
    ],
    selected: {_intent},
    onSelectionChanged: _auth.isBusy
        ? null
        : (value) => _chooseIntent(value.first),
    style: SegmentedButton.styleFrom(
      selectedBackgroundColor: travelBlue,
      selectedForegroundColor: Colors.white,
      backgroundColor: Colors.white,
      foregroundColor: travelInk,
      minimumSize: const Size(0, 48),
      side: const BorderSide(color: travelBorder),
    ),
  );

  Widget _phoneNumberForm() => Form(
    key: _phoneForm,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_intent == PhoneAuthIntent.signup) ...[
            TextFormField(
              key: const ValueKey('auth-name'),
              controller: _name,
              enabled: !_auth.isBusy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.nickname],
              maxLength: 40,
              decoration: InputDecoration(
                labelText: _t('Нэр · сонголтоор', 'Name · optional'),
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
            const SizedBox(height: 12),
          ],
          TextFormField(
            key: const ValueKey('auth-phone'),
            controller: _phone,
            enabled: !_auth.isBusy,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+() \-]')),
              LengthLimitingTextInputFormatter(24),
            ],
            onChanged: (_) {
              if (_auth.error != null) _auth.clearError();
              setState(() {});
            },
            onFieldSubmitted: (_) => _requestCode(),
            decoration: InputDecoration(
              labelText: _t('Утасны дугаар', 'Phone number'),
              prefixText: _phone.text.trim().startsWith('+976')
                  ? null
                  : '+976  ',
              hintText: '9911 2233',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
            validator: (value) => normalizeMongolianPhone(value ?? '') == null
                ? _t(
                    'Монголын 8 оронтой дугаар оруулна уу.',
                    'Enter an eight-digit Mongolian phone number.',
                  )
                : null,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('auth-request-code'),
            onPressed: _auth.isBusy ? null : _requestCode,
            icon: _auth.isBusy
                ? const _AuthSpinner()
                : const Icon(Icons.arrow_forward_rounded, size: 20),
            label: Text(_t('Код авах', 'Get code')),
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
            icon: _auth.isBusy
                ? const _AuthSpinner()
                : const Icon(Icons.check_rounded, size: 20),
            label: Text(_t('Баталгаажуулах', 'Verify code')),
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
  const _AuthSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: travelBorder),
    ),
    child: child,
  );
}

class _AuthMessage extends StatelessWidget {
  const _AuthMessage({required this.text, this.error = false});
  final String text;
  final bool error;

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
          error ? Icons.error_outline_rounded : Icons.science_outlined,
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
