import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'top-up rejects invalid amounts without recording transactions',
    () async {
      final store = AppStore.forTesting();
      addTearDown(store.dispose);

      for (final amount in [-1000, 0, 999, 200001]) {
        expect((await store.topUp(amount)).success, isFalse);
      }
      expect(store.balance, AppStore.initialBalance);
      expect(store.transactions, isEmpty);

      expect((await store.topUp(5000)).success, isTrue);
      expect(store.balance, 15000);
      expect(store.transactions.single.amount, 5000);
      expect(store.transactions.single.kind, 'topup');
    },
  );

  test('balance cannot exceed the demo wallet limit', () async {
    final store = AppStore.forTesting(balance: AppStore.maximumBalance - 500);
    addTearDown(store.dispose);

    expect((await store.topUp(1000)).success, isFalse);
    expect(store.balance, AppStore.maximumBalance - 500);
    expect(store.transactions, isEmpty);
  });

  test(
    'ride uses selected passenger fare and never permits overdraft',
    () async {
      final store = AppStore.forTesting(balance: 2500);
      addTearDown(store.dispose);

      expect((await store.setPassengers(3)).success, isTrue);
      expect((await store.payForRide()).success, isFalse);
      expect(store.balance, 2500);
      expect(store.transactions, isEmpty);

      await store.setPassengers(2);
      expect((await store.payForRide()).success, isTrue);
      expect(store.balance, 500);
      expect(store.transactions.single.amount, -2000);
      expect((await store.setPassengers(0)).success, isFalse);
      expect((await store.setPassengers(6)).success, isFalse);
      expect(store.passengers, 2);
    },
  );

  test('transfer requires a demo recipient and sufficient balance', () async {
    final store = AppStore.forTesting(balance: 5000);
    addTearDown(store.dispose);

    expect((await store.transfer('12345678', 1000)).success, isFalse);
    expect((await store.transfer('99112233', -1000)).success, isFalse);
    expect((await store.transfer('99112233', 6000)).success, isFalse);
    expect(store.balance, 5000);
    expect(store.transactions, isEmpty);

    expect((await store.transfer('99112233', 2000)).success, isTrue);
    expect(store.balance, 3000);
    expect(store.transactions.single.kind, 'transfer');
    expect(store.transactions.single.amount, -2000);
  });

  test(
    'wallet, cards, preferences and favorites survive loading again',
    () async {
      final store = await AppStore.load();
      addTearDown(store.dispose);
      await store.topUp(5000);
      await store.setPassengers(2);
      await store.payForRide();
      await store.addCard('Сургуулийн карт', '2026');
      await store.toggleCardFrozen(store.cards.single.id);
      await store.toggleFavoriteRoute('ch-1');
      await store.toggleFavoriteRoute('ch-7');
      await store.toggleFavoriteRoute('ch-7');

      final reloaded = await AppStore.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.balance, 13000);
      expect(reloaded.passengers, 2);
      expect(reloaded.transactions.map((item) => item.amount), [-2000, 5000]);
      expect(reloaded.cards.single.nickname, 'Сургуулийн карт');
      expect(reloaded.cards.single.lastFour, '2026');
      expect(reloaded.cards.single.frozen, isTrue);
      expect(reloaded.favoriteRouteIds, {'ch-1'});
      expect(
        () => reloaded.favoriteRouteIds.add('new'),
        throwsUnsupportedError,
      );
    },
  );

  test(
    'failed persistence does not deduct funds or add a history record',
    () async {
      var fail = true;
      final store = AppStore.forTesting(saveOverride: (_) async => !fail);
      addTearDown(store.dispose);

      expect((await store.payForRide()).success, isFalse);
      expect(store.balance, AppStore.initialBalance);
      expect(store.transactions, isEmpty);
      expect(store.persistenceError, isNotNull);
      expect(store.isSaving, isFalse);

      fail = false;
      expect((await store.payForRide()).success, isTrue);
      expect(store.balance, AppStore.initialBalance - 1000);
      expect(store.transactions.length, 1);
      expect(store.persistenceError, isNull);
    },
  );

  test(
    'concurrent taps cannot overwrite an in-flight balance update',
    () async {
      final saved = Completer<bool>();
      final store = AppStore.forTesting(saveOverride: (_) => saved.future);
      addTearDown(store.dispose);

      final first = store.payForRide();
      expect(store.isSaving, isTrue);
      final second = await store.payForRide();
      expect(second.success, isFalse);
      saved.complete(true);
      expect((await first).success, isTrue);
      expect(store.balance, 9000);
      expect(store.transactions.length, 1);
    },
  );

  test('invalid saved data opens a recoverable fresh demo', () async {
    SharedPreferences.setMockInitialValues({
      AppStore.storageKey: '{broken json',
    });
    final store = await AppStore.load();
    addTearDown(store.dispose);
    expect(store.recoveryNotice, isNotNull);
    expect(store.balance, AppStore.initialBalance);
    expect((await store.topUp(1000)).success, isTrue);
    final reloaded = await AppStore.load();
    addTearDown(reloaded.dispose);
    expect(reloaded.balance, 11000);
    expect(reloaded.recoveryNotice, isNull);
  });

  test('invalid persisted balance is rejected instead of trusted', () async {
    SharedPreferences.setMockInitialValues({
      AppStore.storageKey: jsonEncode({
        'version': 1,
        'balance': -500,
        'passengers': 1,
        'cards': [],
        'transactions': [],
        'favoriteRouteIds': [],
      }),
    });
    final store = await AppStore.load();
    addTearDown(store.dispose);
    expect(store.balance, AppStore.initialBalance);
    expect(store.recoveryNotice, isNotNull);
  });

  test('cards only accept four trailing digits and can be removed', () async {
    final store = AppStore.forTesting();
    addTearDown(store.dispose);

    expect(
      (await store.addCard('Миний карт', '1234567890123456')).success,
      isFalse,
    );
    expect((await store.addCard('', '2026')).success, isFalse);
    expect((await store.addCard('Миний карт', '2026')).success, isTrue);
    final id = store.cards.single.id;
    expect((await store.addCard('Миний карт', '2026')).success, isFalse);
    expect((await store.toggleCardFrozen(id)).success, isTrue);
    expect(store.cards.single.frozen, isTrue);
    expect((await store.removeCard(id)).success, isTrue);
    expect(store.cards, isEmpty);
  });

  test('QR explicitly identifies itself as a non-payment demo', () {
    final store = AppStore.forTesting();
    addTearDown(store.dispose);
    final qr = Uri.parse(store.demoQrData);
    expect(qr.scheme, 'ubtransit-demo');
    expect(qr.queryParameters['valid_payment'], 'false');
    expect(qr.queryParameters['amount'], '1000');
  });
}
