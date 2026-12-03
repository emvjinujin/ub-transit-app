import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'travel_store.dart';
import 'journey_session.dart';
import 'activity_page.dart' show ActivitySection;
import 'firebase_service.dart' show TransitFirebaseService;
import 'phone_auth.dart';
import 'phone_auth_page.dart';

const _forest = Color(0xFF222222);
const _ivory = Color(0xFFFFFFFF);
const _lime = Color(0xFFEAF1FF);
const _muted = Color(0xFF6A6A6A);

bool _canSyncNickname(PhoneAuthController? auth) =>
    Firebase.apps.isNotEmpty && !(auth?.isDemo ?? false);

class TravelerProfilePage extends StatefulWidget {
  const TravelerProfilePage({
    super.key,
    required this.store,
    required this.session,
    this.auth,
    this.onSavedPlaces,
    this.onSavedJourneys,
  });

  final TravelStore store;
  final JourneySessionStore session;
  final PhoneAuthController? auth;
  final VoidCallback? onSavedPlaces;
  final VoidCallback? onSavedJourneys;

  @override
  State<TravelerProfilePage> createState() => _TravelerProfilePageState();
}

class _TravelerProfilePageState extends State<TravelerProfilePage> {
  String _t(String mn, String en) => widget.store.english ? en : mn;

  Future<void> _setLanguage(bool english) async {
    final saved = await widget.store.setEnglish(english);
    if (!mounted || saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _t(
            'Хэлийг хадгалж чадсангүй. Дахин оролдоорой.',
            'Could not save your language. Please try again.',
          ),
        ),
      ),
    );
  }

  Future<void> _removeName() async {
    final saved = await widget.store.setProfileName(null);
    var cloudSyncFailed = false;
    if (saved && _canSyncNickname(widget.auth)) {
      try {
        await TransitFirebaseService.instance
            .saveNickname('')
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        cloudSyncFailed = true;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved && cloudSyncFailed
              ? _t(
                  'Нэрийг төхөөрөмжөөс арилгалаа. Серверийн өөрчлөлтийг баталгаажуулж чадсангүй.',
                  'Name removed on this device. The server update could not be confirmed.',
                )
              : saved
              ? _t(
                  'Нэрийг арилгалаа. Аяллаа үргэлжлүүлж болно.',
                  'Name removed. You can keep exploring.',
                )
              : _t(
                  'Нэрийг арилгаж чадсангүй. Дахин оролдоорой.',
                  'Could not remove your name. Please try again.',
                ),
        ),
      ),
    );
  }

  Future<void> _editName() async {
    final cloudSyncFailed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _ivory,
      showDragHandle: true,
      builder: (context) =>
          _TravelerNameSheet(store: widget.store, auth: widget.auth),
    );
    if (!mounted || cloudSyncFailed != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _t(
            'Нэрийг төхөөрөмж дээр хадгаллаа. Сервертэй синк хийж чадсангүй.',
            'Name saved on this device. Cloud sync could not be confirmed.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final name = widget.store.profileName;
      final hasName = name != null && name.trim().isNotEmpty;
      return ColoredBox(
        color: _ivory,
        child: SafeArea(
          top: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('ТАНЫ АЯЛАЛ', 'YOUR JOURNEY'),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t('Таны профайл', 'Your profile'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 32,
                        letterSpacing: -.6,
                        height: 1.15,
                        color: _forest,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t(
                        'Хэлээ сонгоод, дараагийн аяллаа өөртөө тохируулаарай.',
                        'Choose your language and make your next journey your own.',
                      ),
                      style: const TextStyle(color: _muted, height: 1.6),
                    ),
                    const SizedBox(height: 26),
                    if (widget.auth != null) ...[
                      PhoneAccountPanel(
                        controller: widget.auth!,
                        english: widget.store.english,
                      ),
                      const SizedBox(height: 18),
                    ],
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: _forest,
                              shape: BoxShape.circle,
                            ),
                            child: hasName
                                ? Text(
                                    name!.trim().characters.first.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            hasName
                                ? _t('Сайн уу, $name', 'Hello, $name')
                                : _t(
                                    'Тавтай морил, аялагч аа',
                                    'Welcome, traveler',
                                  ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 25,
                              color: _forest,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _t(
                              'Маршрут хайж, тээврийн хувилбаруудыг харьцуулж, '
                                  'аяллаа хадгалахад бүртгэл шаардахгүй.',
                              'Search routes, compare transport, and save journeys '
                                  'without signing up.',
                            ),
                            style: const TextStyle(
                              color: _muted,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _forest,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: widget.store.isSaving ? null : _editName,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(
                              hasName
                                  ? _t('Нэрээ өөрчлөх', 'Edit your name')
                                  : _t(
                                      'Нэрээ нэмэх · сонголтоор',
                                      'Add a name · optional',
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _surface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.language_rounded,
                            _t('Аппын хэл', 'App language'),
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final narrow = constraints.maxWidth < 290;
                              final choices = [
                                _languageChoice('Монгол', false),
                                _languageChoice('English', true),
                              ];
                              return narrow
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        choices[0],
                                        const SizedBox(height: 10),
                                        choices[1],
                                      ],
                                    )
                                  : Row(
                                      children: [
                                        Expanded(child: choices[0]),
                                        const SizedBox(width: 10),
                                        Expanded(child: choices[1]),
                                      ],
                                    );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _surface(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.bookmark_outline_rounded,
                            size: 27,
                            color: _forest,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _t('Хадгалсан аялал', 'Saved journeys'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _forest,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _t(
                                    '“Идэвх” хэсгээс хадгалсан аяллаа нээгээрэй.',
                                    'Find saved plans in Activity.',
                                  ),
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${widget.store.savedJourneyIds.length}',
                            style: const TextStyle(
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              color: _forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ActivitySection(
                      session: widget.session,
                      english: widget.store.english,
                      onSavedPlaces: widget.onSavedPlaces ?? () {},
                      onSavedJourneys: widget.onSavedJourneys ?? () {},
                    ),
                    const SizedBox(height: 18),
                    _surface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.location_off_outlined,
                            _t('Байршлын нууцлал', 'Location privacy'),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _t(
                              'Одоогоор GPS ашиглахгүй. Байршлын зөвшөөрөл өгөхгүйгээр эхлэх газраа гараар сонгож болно.',
                              'GPS is not used in this MVP. Choose an origin manually without granting location permission.',
                            ),
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 13,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    _sectionHeader(
                      Icons.phone_iphone_rounded,
                      _t('Энэ төхөөрөмж дээр', 'On this device'),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _canSyncNickname(widget.auth)
                          ? _t(
                              'Нэрийг Firebase аккаунттай синк хийнэ. Хэл болон хадгалсан аяллууд энэ төхөөрөмж дээр хадгалагдана.',
                              'Your nickname syncs with your Firebase account. Language and saved journeys stay on this device.',
                            )
                          : _t(
                              'Нэр, хэл, хадгалсан аяллууд энэ төхөөрөмжийн '
                                  'хөтөч эсвэл апп дээр хадгалагдана. Өөр төхөөрөмжид '
                                  'автоматаар шилжихгүй.',
                              'Your name, language, and saved journeys stay in this '
                                  'browser or app. They do not sync to other devices.',
                            ),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.7,
                      ),
                    ),
                    if (hasName) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: _forest,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: 12,
                          ),
                        ),
                        onPressed: widget.store.isSaving ? null : _removeName,
                        icon: const Icon(
                          Icons.person_remove_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _t('Хадгалсан нэрийг арилгах', 'Remove saved name'),
                        ),
                      ),
                    ],
                    if (widget.store.error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 20,
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.store.error!,
                                style: TextStyle(
                                  height: 1.5,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _languageChoice(String label, bool english) {
    final selected = widget.store.english == english;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: _forest,
        backgroundColor: selected ? _lime : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        side: BorderSide(color: selected ? _forest : const Color(0xFFDDE5DC)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: widget.store.isSaving ? null : () => _setLanguage(english),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check_circle_outline_rounded, size: 18),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title) => Row(
    children: [
      Icon(icon, size: 22, color: _forest),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: _forest,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );

  Widget _surface({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFEBEBEB)),
    ),
    child: child,
  );
}

class _TravelerNameSheet extends StatefulWidget {
  const _TravelerNameSheet({required this.store, this.auth});

  final TravelStore store;
  final PhoneAuthController? auth;

  @override
  State<_TravelerNameSheet> createState() => _TravelerNameSheetState();
}

class _TravelerNameSheetState extends State<_TravelerNameSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _saving = false;
  String? _saveError;

  String _t(String mn, String en) => widget.store.english ? en : mn;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.store.profileName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final trimmed = _controller.text.trim();
    final saved = await widget.store.setProfileName(trimmed);
    var cloudSyncFailed = false;
    if (saved && _canSyncNickname(widget.auth)) {
      try {
        await TransitFirebaseService.instance
            .saveNickname(trimmed)
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        cloudSyncFailed = true;
      }
    }
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop(cloudSyncFailed);
    } else {
      setState(() {
        _saving = false;
        _saveError = _t(
          'Хадгалж чадсангүй. Дахин оролдоорой.',
          'Could not save your name. Please try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        8,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _t('Таныг юу гэж дуудах вэ?', 'What should we call you?'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 25,
                  color: _forest,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _canSyncNickname(widget.auth)
                    ? _t(
                        'Нэрийг энэ төхөөрөмж дээр хадгалж, Firebase аккаунттай синк хийнэ.',
                        'Your nickname is saved on this device and synced with your Firebase account.',
                      )
                    : _t(
                        'Нэр зөвхөн энэ төхөөрөмж дээр хадгалагдана.',
                        'Your name is saved only on this device.',
                      ),
                style: const TextStyle(color: _muted, height: 1.5),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _controller,
                autofocus: true,
                enabled: !_saving,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: _t('Нэр эсвэл хоч', 'Name or nickname'),
                  hintText: _t('Жишээ нь: Номин', 'For example: Alex'),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return _t('Нэрээ оруулаарай.', 'Please enter a name.');
                  }
                  if (value.trim().length > 40) {
                    return _t(
                      '40 хүртэл тэмдэгт оруулаарай.',
                      'Use up to 40 characters.',
                    );
                  }
                  return null;
                },
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_t('Нэрийг хадгалах', 'Save name')),
                ),
              ),
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: Text(_t('Дараа болъё', 'Maybe later')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
