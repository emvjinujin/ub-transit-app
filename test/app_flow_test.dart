import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/app_store.dart';
import 'package:ub_transit_app/journey_session.dart';
import 'package:ub_transit_app/main.dart';
import 'package:ub_transit_app/map_source.dart';
import 'package:ub_transit_app/travel_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'five tabs and destination search complete an offline sample journey',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final travel = await TravelStore.load();
      final wallet = AppStore.forTesting();
      final session = JourneySessionStore.forTesting();
      addTearDown(travel.dispose);
      addTearDown(wallet.dispose);
      addTearDown(session.dispose);
      await session.setHistoryEnabled(true);
      await tester.pumpWidget(
        UbTransitApp(
          store: wallet,
          travelStore: travel,
          session: session,
          mapSource: const OfflineMapSource(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('UB Smart Transit'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'sukhbaatar');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сүхбаатарын талбай').first);
      await tester.pumpAndSettle();
      final compare = find.text('Жишээ замуудыг харьцуулах');
      await tester.ensureVisible(compare);
      await tester.tap(compare);
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('city-route-0'));
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Үнэ тодорхойгүй'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('start-sample-journey')));
      await tester.pumpAndSettle();
      expect(session.active, isNotNull);
      for (var step = 0; step < 30 && !session.completed; step++) {
        final advance = find.byKey(const ValueKey('journey-advance'));
        await tester.ensureVisible(advance);
        await tester.tap(advance);
        await tester.pumpAndSettle();
      }
      expect(session.completed, isTrue);
      expect(session.history, hasLength(1));
      expect(wallet.balance, AppStore.initialBalance);
      expect(find.text('Туршилт дууслаа'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('all primary tabs remain navigable without GPS or map tiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final travel = await TravelStore.load();
    final wallet = AppStore.forTesting();
    final session = JourneySessionStore.forTesting();
    addTearDown(travel.dispose);
    addTearDown(wallet.dispose);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      UbTransitApp(
        store: wallet,
        travelStore: travel,
        session: session,
        mapSource: const OfflineMapSource(),
      ),
    );
    await tester.pumpAndSettle();
    for (final key in [
      'tab-routes',
      'tab-wallet',
      'tab-activity',
      'tab-profile',
      'tab-map',
    ]) {
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: key);
    }
    expect(session.historyEnabled, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
