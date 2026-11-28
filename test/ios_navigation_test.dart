import 'package:flutter/cupertino.dart';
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

  testWidgets(
    'iOS shell selects every tab and reserves the home indicator inset',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(bottom: 34)
        ..viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      SharedPreferences.setMockInitialValues({});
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

      final tabBar = find.byType(CupertinoTabBar);
      expect(tabBar, findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      final bar = tester.widget<CupertinoTabBar>(tabBar);
      expect(bar.items.map((item) => item.label), [
        'Газрын зураг',
        'Чиглэл',
        'Хэтэвч',
        'Идэвх',
        'Профайл',
      ]);
      expect(tester.getSize(tabBar).height, bar.height + 34);

      final tabKeys = [
        'tab-map',
        'tab-routes',
        'tab-wallet',
        'tab-activity',
        'tab-profile',
      ];
      for (final index in [1, 2, 3, 4, 0]) {
        await tester.tap(find.byKey(ValueKey(tabKeys[index])));
        await tester.pumpAndSettle();
        expect(tester.widget<CupertinoTabBar>(tabBar).currentIndex, index);
        expect(tester.takeException(), isNull);
      }
      expect(find.text('UB Smart Transit').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
