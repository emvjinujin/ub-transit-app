import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'app_store.dart';

const _purple = Color(0xFF1769FF);
const _ink = Color(0xFF172033);
const _muted = Color(0xFF687386);
const _lavender = Color(0xFFF6F8FB);

class WalletPage extends StatelessWidget {
  const WalletPage({
    super.key,
    required this.store,
    required this.onMenu,
    required this.onCards,
  });

  final AppStore store;
  final VoidCallback onMenu;
  final VoidCallback onCards;

  Future<void> _moneySheet(
    BuildContext context, {
    bool transfer = false,
  }) async {
    final result = await showModalBottomSheet<StoreResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (_) => _MoneySheet(store: store, transfer: transfer),
    );
    if (context.mounted && result != null) _showResult(context, result);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: onMenu,
                      tooltip: 'Цэс',
                      icon: const Icon(Icons.menu_rounded, color: _ink),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.directions_bus_rounded,
                            color: _purple,
                            size: 25,
                          ),
                          SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'UB Transit',
                              style: TextStyle(
                                color: _purple,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                letterSpacing: -0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Мэдэгдэл'),
                          content: const Text(
                            'Шинэ мэдэгдэл алга.\n\nЭнэ хувилбарт мэдэгдэл нь демо бөгөөд автобусны бодит мэдээлэл ирэхгүй.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Ойлголоо'),
                            ),
                          ],
                        ),
                      ),
                      tooltip: 'Мэдэгдэл',
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Хэтэвч',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Хотын аялал таны гар утсанд',
                  style: TextStyle(color: _muted, fontSize: 14),
                ),
                const SizedBox(height: 20),
                if (store.recoveryNotice != null) ...[
                  _Notice(
                    text: store.recoveryNotice!,
                    icon: Icons.info_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                ],
                if (store.persistenceError != null) ...[
                  _Notice(
                    text: store.persistenceError!,
                    icon: Icons.error_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: _purple.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _purple.withValues(alpha: 0.06),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Демо үлдэгдэл',
                              style: TextStyle(color: _muted, fontSize: 13),
                            ),
                          ),
                          _DemoBadge(),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        formatTugrik(store.balance),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                          letterSpacing: -1.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: store.isSaving
                                ? null
                                : () => _moneySheet(context),
                            icon: const Icon(Icons.add_rounded, size: 19),
                            label: const Text('Цэнэглэх'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _purple,
                              side: const BorderSide(color: _purple),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: store.isSaving
                                ? null
                                : () => _moneySheet(context, transfer: true),
                            tooltip: 'Демо шилжүүлэг',
                            style: IconButton.styleFrom(
                              foregroundColor: _purple,
                              side: BorderSide(
                                color: _purple.withValues(alpha: 0.4),
                              ),
                            ),
                            icon: const Icon(Icons.swap_horiz_rounded),
                          ),
                          IconButton.outlined(
                            onPressed: onCards,
                            tooltip: 'Миний карт',
                            style: IconButton.styleFrom(
                              foregroundColor: _purple,
                              side: BorderSide(
                                color: _purple.withValues(alpha: 0.4),
                              ),
                            ),
                            icon: const Icon(Icons.credit_card_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Divider(color: _lavender, height: 1),
                      const SizedBox(height: 22),
                      LayoutBuilder(
                        builder: (context, constraints) => Center(
                          child: Semantics(
                            label: 'Демо QR. Бодит төлбөр хийхгүй.',
                            image: true,
                            child: Container(
                              decoration: BoxDecoration(
                                color: _lavender,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.all(12),
                              child: QrImageView(
                                data: store.demoQrData,
                                size: math.min(
                                  194.0,
                                  math.max(100.0, constraints.maxWidth - 24),
                                ),
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.all(12),
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: _ink,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      const Text(
                        'ДЕМО QR · ТӨЛБӨРТ АШИГЛАХГҮЙ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: _purple,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Зорчигчийн тоо',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            onPressed: store.isSaving || store.passengers <= 1
                                ? null
                                : () async {
                                    final result = await store.setPassengers(
                                      store.passengers - 1,
                                    );
                                    if (context.mounted && !result.success) {
                                      _showResult(context, result);
                                    }
                                  },
                            tooltip: 'Зорчигч хасах',
                            style: IconButton.styleFrom(
                              backgroundColor: _lavender,
                              foregroundColor: _purple,
                            ),
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Semantics(
                              liveRegion: true,
                              label: '${store.passengers} зорчигч',
                              child: Text(
                                '${store.passengers}',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed:
                                store.isSaving ||
                                    store.passengers >=
                                        AppStore.maximumPassengers
                                ? null
                                : () async {
                                    final result = await store.setPassengers(
                                      store.passengers + 1,
                                    );
                                    if (context.mounted && !result.success) {
                                      _showResult(context, result);
                                    }
                                  },
                            tooltip: 'Зорчигч нэмэх',
                            style: IconButton.styleFrom(
                              backgroundColor: _lavender,
                              foregroundColor: _purple,
                            ),
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: _lavender, height: 1),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Демо үнэ · ${formatTugrik(store.farePerPassenger)} / хүн',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                          Text(
                            formatTugrik(store.totalFare),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _purple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: store.isSaving
                            ? null
                            : () async {
                                final result = await store.payForRide();
                                if (context.mounted) {
                                  _showResult(context, result);
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: _purple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.directions_bus_rounded,
                          size: 20,
                        ),
                        label: const Text(
                          'Демо зорчилт бүртгэх',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const _Notice(
                  text:
                      'Сургалтын демо хэтэвч. Цэнэглэлт, шилжүүлэг нь зөвхөн энэ төхөөрөмжид хадгалагдана. Бодит мөнгө, автобусны төлбөртэй холбогдоогүй.',
                  icon: Icons.science_outlined,
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEDE9F2)),
                  ),
                  child: const ExpansionTile(
                    shape: Border(),
                    collapsedShape: Border(),
                    leading: Icon(Icons.verified_user_outlined, color: _purple),
                    title: Text(
                      'Хөнгөлөлттэй зорчих эрх',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    childrenPadding: EdgeInsets.fromLTRB(18, 0, 18, 18),
                    children: [
                      Text(
                        'Оюутан, ахмад настан болон бусад хөнгөлөлтийг шалгах үйлчилгээг дараагийн хувилбарт холбоно. Энэ демо нь эрх баталгаажуулахгүй, бүх зорчилт жишээ үнээр тооцогдоно.',
                        style: TextStyle(color: _muted, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HistoryPage(store: store),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded, size: 20),
                  label: const Text('Гүйлгээний түүх харах'),
                  style: TextButton.styleFrom(foregroundColor: _purple),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: _lavender,
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'ДЕМО',
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        color: _purple,
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _lavender,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: _purple),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF71617E),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

void _showResult(BuildContext context, StoreResult result) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? _ink : const Color(0xFFAF3E47),
      ),
    );
}

class _MoneySheet extends StatefulWidget {
  const _MoneySheet({required this.store, required this.transfer});

  final AppStore store;
  final bool transfer;

  @override
  State<_MoneySheet> createState() => _MoneySheetState();
}

class _MoneySheetState extends State<_MoneySheet> {
  final _amount = TextEditingController(text: '5000');
  final _phone = TextEditingController();
  bool _pending = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pending) return;
    setState(() {
      _pending = true;
      _error = null;
    });
    final amount = int.tryParse(_amount.text) ?? 0;
    final result = widget.transfer
        ? await widget.store.transfer(_phone.text, amount)
        : await widget.store.topUp(amount);
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, result);
    } else {
      setState(() {
        _pending = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 28,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.transfer ? 'Демо шилжүүлэг' : 'Хэтэвч цэнэглэх',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Зөвхөн демо үлдэгдэл өөрчлөгдөнө. Бодит мөнгө шилжихгүй.',
          style: TextStyle(color: _muted, height: 1.4),
        ),
        const SizedBox(height: 22),
        if (widget.transfer) ...[
          TextField(
            controller: _phone,
            enabled: !_pending,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            decoration: const InputDecoration(
              labelText: 'Демо хүлээн авагчийн дугаар',
              hintText: '99112233',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Жишээ бүртгэл: 99112233 эсвэл 88112233',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 18),
        ],
        TextField(
          controller: _amount,
          enabled: !_pending,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: const InputDecoration(
            labelText: 'Дүн',
            suffixText: '₮',
            helperText: '1,000–200,000₮',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [5000, 10000, 20000]
              .map(
                (amount) => ActionChip(
                  label: Text(formatTugrik(amount)),
                  onPressed: _pending
                      ? null
                      : () => setState(() => _amount.text = '$amount'),
                  backgroundColor: _lavender,
                  side: BorderSide.none,
                ),
              )
              .toList(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFAF3E47)),
            ),
          ),
        ],
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _pending ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: _purple,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(
            _pending
                ? 'Хадгалж байна…'
                : widget.transfer
                ? 'Демо шилжүүлэг хийх'
                : 'Демо цэнэглэлт хийх',
          ),
        ),
      ],
    ),
  );
}

class CardsPage extends StatelessWidget {
  const CardsPage({super.key, required this.store});

  final AppStore store;

  Future<void> _add(BuildContext context) async {
    final result = await showModalBottomSheet<StoreResult>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AddCardSheet(store: store),
    );
    if (context.mounted && result != null) _showResult(context, result);
  }

  Future<void> _remove(BuildContext context, DemoCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Демо карт хасах уу?'),
        content: Text('“${card.nickname}” картын локал бүртгэлийг хасна.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Хасах'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final result = await store.removeCard(card.id);
      if (context.mounted) _showResult(context, result);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Миний карт')),
    body: AnimatedBuilder(
      animation: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _Notice(
            text:
                'Картын нэр болон сүүлийн 4 орон л хадгалагдана. Энэ нь демо бүртгэл; бодит картын үлдэгдэл, эрх, төлөв өөрчлөхгүй.',
            icon: Icons.credit_card_rounded,
          ),
          const SizedBox(height: 20),
          if (store.cards.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32, horizontal: 8),
              child: Column(
                children: [
                  Icon(Icons.add_card_rounded, size: 52, color: _purple),
                  SizedBox(height: 16),
                  Text(
                    'Одоогоор карт нэмээгүй байна',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Нэр өгөөд сүүлийн 4 орноор нь демо карт нэмээрэй.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                ],
              ),
            ),
          ...store.cards.map(
            (card) => Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: card.frozen
                      ? [const Color(0xFF6F6977), const Color(0xFF918B98)]
                      : [const Color(0xFF1769FF), const Color(0xFF548FFF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'UB TRANSIT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      Text(
                        'ДЕМО',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    card.nickname,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '••••  ${card.lastFour}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    card.frozen
                        ? 'Демо төлөв: түр зогсоосон'
                        : 'Демо төлөв: идэвхтэй',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: store.isSaving
                            ? null
                            : () async {
                                final result = await store.toggleCardFrozen(
                                  card.id,
                                );
                                if (context.mounted) {
                                  _showResult(context, result);
                                }
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        icon: Icon(
                          card.frozen
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                          size: 17,
                        ),
                        label: Text(card.frozen ? 'Сэргээх' : 'Түр зогсоох'),
                      ),
                      TextButton.icon(
                        onPressed: store.isSaving
                            ? null
                            : () => _remove(context, card),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Хасах'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: store.isSaving || store.cards.length >= 5
                ? null
                : () => _add(context),
            style: FilledButton.styleFrom(
              backgroundColor: _purple,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              store.cards.length >= 5
                  ? '5 картын хязгаарт хүрсэн'
                  : 'Демо карт нэмэх',
            ),
          ),
        ],
      ),
    ),
  );
}

class _AddCardSheet extends StatefulWidget {
  const _AddCardSheet({required this.store});
  final AppStore store;

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  final _name = TextEditingController();
  final _digits = TextEditingController();
  String? _error;
  bool _pending = false;

  @override
  void dispose() {
    _name.dispose();
    _digits.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_pending) return;
    setState(() {
      _pending = true;
      _error = null;
    });
    final result = await widget.store.addCard(_name.text, _digits.text);
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, result);
    } else {
      setState(() {
        _pending = false;
        _error = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      24,
      0,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 28,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Демо карт нэмэх',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        const Text(
          'Картын бүтэн дугаар, банкны мэдээлэл хэрэггүй.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _name,
          enabled: !_pending,
          maxLength: 30,
          decoration: const InputDecoration(
            labelText: 'Картын нэр',
            hintText: 'Миний карт',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _digits,
          enabled: !_pending,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: const InputDecoration(
            labelText: 'Сүүлийн 4 орон',
            hintText: '2026',
            border: OutlineInputBorder(),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFAF3E47)),
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _pending ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: _purple,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(_pending ? 'Хадгалж байна…' : 'Демо карт нэмэх'),
        ),
      ],
    ),
  );
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Гүйлгээний түүх')),
    body: AnimatedBuilder(
      animation: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _Notice(
            text:
                'Зөвхөн энэ төхөөрөмжийн сүүлийн 100 демо үйлдэл. Бодит төлбөрийн баримт биш.',
            icon: Icons.receipt_long_outlined,
          ),
          const SizedBox(height: 20),
          if (store.transactions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Column(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 52, color: _purple),
                  SizedBox(height: 18),
                  Text(
                    'Одоогоор гүйлгээ алга',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Демо цэнэглэлт эсвэл зорчилт хийж үзээрэй.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted),
                  ),
                ],
              ),
            ),
          ...store.transactions.map(
            (item) => Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFEDE9F2))),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: _lavender,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      item.kind == 'topup'
                          ? Icons.add_rounded
                          : item.kind == 'ride'
                          ? Icons.directions_bus_rounded
                          : Icons.swap_horiz_rounded,
                      color: _purple,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _formatDate(item.createdAt),
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${item.amount > 0 ? '+' : ''}${formatTugrik(item.amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: item.amount > 0
                                ? const Color(0xFF2C8B68)
                                : _ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}.${two(local.month)}.${two(local.day)} · ${two(local.hour)}:${two(local.minute)}';
  }
}
