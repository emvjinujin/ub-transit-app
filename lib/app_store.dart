import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StoreResult {
  const StoreResult(this.success, this.message);

  final bool success;
  final String message;
}

class DemoCard {
  const DemoCard({
    required this.id,
    required this.nickname,
    required this.lastFour,
    this.frozen = false,
  });

  final String id;
  final String nickname;
  final String lastFour;
  final bool frozen;

  DemoCard get toggled =>
      DemoCard(id: id, nickname: nickname, lastFour: lastFour, frozen: !frozen);

  Map<String, Object> toJson() => {
    'id': id,
    'nickname': nickname,
    'lastFour': lastFour,
    'frozen': frozen,
  };

  static DemoCard fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nickname = json['nickname'];
    final lastFour = json['lastFour'];
    final frozen = json['frozen'];
    if (id is! String ||
        id.isEmpty ||
        nickname is! String ||
        nickname.trim().isEmpty ||
        nickname.length > 30 ||
        lastFour is! String ||
        !RegExp(r'^\d{4}$').hasMatch(lastFour) ||
        frozen is! bool) {
      throw const FormatException('Invalid demo card');
    }
    return DemoCard(
      id: id,
      nickname: nickname,
      lastFour: lastFour,
      frozen: frozen,
    );
  }
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.createdAt,
    required this.kind,
  });

  final String id;
  final String title;
  final int amount;
  final DateTime createdAt;
  final String kind;

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'createdAt': createdAt.toIso8601String(),
    'kind': kind,
  };

  static WalletTransaction fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final amount = json['amount'];
    final date = json['createdAt'];
    final kind = json['kind'];
    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        title.length > 200 ||
        amount is! int ||
        amount.abs() > AppStore.maximumBalance ||
        date is! String ||
        DateTime.tryParse(date) == null ||
        !['topup', 'transfer', 'ride'].contains(kind)) {
      throw const FormatException('Invalid wallet history');
    }
    return WalletTransaction(
      id: id,
      title: title,
      amount: amount,
      createdAt: DateTime.parse(date),
      kind: kind as String,
    );
  }
}

class _SavedState {
  const _SavedState({
    this.balance = AppStore.initialBalance,
    this.passengers = 1,
    this.cards = const [],
    this.transactions = const [],
    this.favoriteRouteIds = const {},
  });

  final int balance;
  final int passengers;
  final List<DemoCard> cards;
  final List<WalletTransaction> transactions;
  final Set<String> favoriteRouteIds;

  _SavedState copyWith({
    int? balance,
    int? passengers,
    List<DemoCard>? cards,
    List<WalletTransaction>? transactions,
    Set<String>? favoriteRouteIds,
  }) => _SavedState(
    balance: balance ?? this.balance,
    passengers: passengers ?? this.passengers,
    cards: cards ?? this.cards,
    transactions: transactions ?? this.transactions,
    favoriteRouteIds: favoriteRouteIds ?? this.favoriteRouteIds,
  );

  Map<String, Object> toJson() => {
    'version': 1,
    'balance': balance,
    'passengers': passengers,
    'cards': cards.map((card) => card.toJson()).toList(),
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'favoriteRouteIds': favoriteRouteIds.toList(),
  };

  static _SavedState fromJson(Map<String, dynamic> json) {
    final balance = json['balance'];
    final passengers = json['passengers'];
    final cards = json['cards'];
    final transactions = json['transactions'];
    final favorites = json['favoriteRouteIds'];
    if (json['version'] != 1 ||
        balance is! int ||
        balance < 0 ||
        balance > AppStore.maximumBalance ||
        passengers is! int ||
        passengers < 1 ||
        passengers > AppStore.maximumPassengers ||
        cards is! List ||
        cards.length > 5 ||
        transactions is! List ||
        transactions.length > 100 ||
        favorites is! List ||
        favorites.any((id) => id is! String || id.isEmpty || id.length > 100)) {
      throw const FormatException('Invalid saved state');
    }
    final parsedCards = cards
        .map(
          (item) => DemoCard.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    if (parsedCards.map((item) => item.id).toSet().length !=
        parsedCards.length) {
      throw const FormatException('Duplicate demo card');
    }
    return _SavedState(
      balance: balance,
      passengers: passengers,
      cards: parsedCards,
      transactions: transactions
          .map(
            (item) => WalletTransaction.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      favoriteRouteIds: favorites.cast<String>().toSet(),
    );
  }
}

/// Local demonstration data. No bank, transit operator or payment service is
/// contacted by any operation in this store.
class AppStore extends ChangeNotifier {
  AppStore._(
    this._preferences,
    this._state, {
    this.recoveryNotice,
    Future<bool> Function(String)? saveOverride,
  }) : _saveOverride = saveOverride;

  @visibleForTesting
  factory AppStore.forTesting({
    int balance = initialBalance,
    SharedPreferences? preferences,
    Future<bool> Function(String)? saveOverride,
  }) {
    if (balance < 0 || balance > maximumBalance) {
      throw ArgumentError.value(balance, 'balance');
    }
    return AppStore._(
      preferences,
      _SavedState(balance: balance),
      saveOverride: saveOverride,
    );
  }

  static const storageKey = 'ub_transit_demo_v1';
  static const initialBalance = 10000;
  static const maximumBalance = 1000000;
  static const maximumPassengers = 5;
  static const demoRecipientPhones = ['99112233', '88112233'];

  final SharedPreferences? _preferences;
  final Future<bool> Function(String)? _saveOverride;
  _SavedState _state;
  bool _isSaving = false;
  bool _disposed = false;
  String? _persistenceError;
  final String? recoveryNotice;

  int get balance => _state.balance;
  int get passengers => _state.passengers;
  int get farePerPassenger => 1000;
  int get totalFare => passengers * farePerPassenger;
  bool get isSaving => _isSaving;
  String? get persistenceError => _persistenceError;
  List<DemoCard> get cards => List.unmodifiable(_state.cards);
  List<WalletTransaction> get transactions =>
      List.unmodifiable(_state.transactions);
  Set<String> get favoriteRouteIds => Set.unmodifiable(_state.favoriteRouteIds);
  String get demoQrData => Uri(
    scheme: 'ubtransit-demo',
    host: 'wallet',
    queryParameters: {
      'passengers': '$passengers',
      'amount': '$totalFare',
      'valid_payment': 'false',
    },
  ).toString();

  static Future<AppStore> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(storageKey);
      if (stored == null) {
        return AppStore._(preferences, const _SavedState());
      }
      return AppStore._(
        preferences,
        _SavedState.fromJson(
          Map<String, dynamic>.from(jsonDecode(stored) as Map),
        ),
      );
    } catch (_) {
      return AppStore._(
          preferences,
          const _SavedState(),
          recoveryNotice: preferences == null
              ? 'Хадгалсан мэдээллийг нээж чадсангүй. Өөрчлөлт хадгалах боломжгүй байна.'
              : 'Хадгалсан демо мэдээлэл гэмтсэн тул эхний төлөвийг нээлээ.',
        )
        .._persistenceError = preferences == null
            ? 'Хадгалах сан нээгдсэнгүй. Аппыг дахин нээгээд оролдоорой.'
            : null;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<StoreResult> _commit(_SavedState next, String message) async {
    if (_isSaving) {
      return const StoreResult(
        false,
        'Өмнөх өөрчлөлт хадгалагдаж байна. Түр хүлээнэ үү.',
      );
    }
    // A missing preference store is allowed only for the explicit test factory.
    if (_preferences == null && recoveryNotice != null) {
      return StoreResult(false, _persistenceError!);
    }
    _isSaving = true;
    _notify();
    try {
      final encoded = jsonEncode(next.toJson());
      final saved = _saveOverride != null
          ? await _saveOverride(encoded)
          : _preferences == null ||
                await _preferences.setString(storageKey, encoded);
      if (!saved) throw StateError('Local storage refused write');
      _state = next;
      _persistenceError = null;
      return StoreResult(true, message);
    } catch (_) {
      _persistenceError = 'Өөрчлөлтийг хадгалж чадсангүй. Дахин оролдоорой.';
      return StoreResult(false, _persistenceError!);
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  List<WalletTransaction> _withTransaction(
    String kind,
    String title,
    int amount,
  ) => [
    WalletTransaction(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      amount: amount,
      createdAt: DateTime.now(),
      kind: kind,
    ),
    ..._state.transactions,
  ].take(100).toList();

  Future<StoreResult> setPassengers(int count) async {
    if (count < 1 || count > maximumPassengers) {
      return const StoreResult(false, 'Зорчигчийн тоо 1–5 байна.');
    }
    return _commit(
      _state.copyWith(passengers: count),
      'Зорчигчийн тоо өөрчлөгдлөө.',
    );
  }

  Future<StoreResult> topUp(int amount) async {
    if (amount < 1000 || amount > 200000) {
      return const StoreResult(false, '1,000–200,000₮ дүн оруулна уу.');
    }
    if (balance + amount > maximumBalance) {
      return const StoreResult(
        false,
        'Демо үлдэгдэл 1,000,000₮-өөс хэтрэхгүй.',
      );
    }
    return _commit(
      _state.copyWith(
        balance: balance + amount,
        transactions: _withTransaction('topup', 'Демо цэнэглэлт', amount),
      ),
      'Демо хэтэвч цэнэглэгдлээ. Бодит мөнгө шилжээгүй.',
    );
  }

  Future<StoreResult> transfer(String phone, int amount) async {
    if (!demoRecipientPhones.contains(phone.trim())) {
      return const StoreResult(
        false,
        'Демо бүртгэл олдсонгүй. 99112233 эсвэл 88112233 ашиглана уу.',
      );
    }
    if (amount < 1000 || amount > 200000) {
      return const StoreResult(false, '1,000–200,000₮ дүн оруулна уу.');
    }
    if (amount > balance) {
      return const StoreResult(false, 'Демо үлдэгдэл хүрэлцэхгүй байна.');
    }
    return _commit(
      _state.copyWith(
        balance: balance - amount,
        transactions: _withTransaction(
          'transfer',
          'Демо шилжүүлэг · ${phone.trim()}',
          -amount,
        ),
      ),
      'Демо шилжүүлэг бүртгэгдлээ. Бодит мөнгө шилжээгүй.',
    );
  }

  Future<StoreResult> payForRide() async {
    if (balance < totalFare) {
      return const StoreResult(
        false,
        'Үлдэгдэл хүрэлцэхгүй байна. Демо хэтэвчээ цэнэглэнэ үү.',
      );
    }
    return _commit(
      _state.copyWith(
        balance: balance - totalFare,
        transactions: _withTransaction(
          'ride',
          'Демо зорчилт · $passengers хүн',
          -totalFare,
        ),
      ),
      'Демо зорчилт бүртгэгдлээ. Энэ нь автобусны тасалбар биш.',
    );
  }

  Future<StoreResult> addCard(String nickname, String lastFour) async {
    final name = nickname.trim();
    final digits = lastFour.trim();
    if (name.isEmpty || name.length > 30) {
      return const StoreResult(false, 'Картын нэр 1–30 тэмдэгт байна.');
    }
    if (!RegExp(r'^\d{4}$').hasMatch(digits)) {
      return const StoreResult(false, 'Зөвхөн сүүлийн 4 орон оруулна уу.');
    }
    if (cards.length >= 5) {
      return const StoreResult(false, 'Хамгийн ихдээ 5 демо карт хадгална.');
    }
    if (cards.any((card) => card.nickname == name && card.lastFour == digits)) {
      return const StoreResult(
        false,
        'Энэ демо карт аль хэдийн нэмэгдсэн байна.',
      );
    }
    return _commit(
      _state.copyWith(
        cards: [
          ...cards,
          DemoCard(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            nickname: name,
            lastFour: digits,
          ),
        ],
      ),
      'Демо карт нэмэгдлээ.',
    );
  }

  Future<StoreResult> toggleCardFrozen(String id) async {
    if (!cards.any((card) => card.id == id)) {
      return const StoreResult(false, 'Карт олдсонгүй.');
    }
    return _commit(
      _state.copyWith(
        cards: cards
            .map((card) => card.id == id ? card.toggled : card)
            .toList(),
      ),
      'Демо картын төлөв өөрчлөгдлөө.',
    );
  }

  Future<StoreResult> removeCard(String id) async {
    if (!cards.any((card) => card.id == id)) {
      return const StoreResult(false, 'Карт олдсонгүй.');
    }
    return _commit(
      _state.copyWith(cards: cards.where((card) => card.id != id).toList()),
      'Демо карт хасагдлаа.',
    );
  }

  Future<void> toggleFavoriteRoute(String id) async {
    if (id.trim().isEmpty || id.length > 100) return;
    final updated = {...favoriteRouteIds};
    if (!updated.remove(id)) updated.add(id);
    await _commit(
      _state.copyWith(favoriteRouteIds: updated),
      'Чиглэл хадгалагдлаа.',
    );
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

String formatTugrik(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${amount < 0 ? '−' : ''}$digits₮';
}
