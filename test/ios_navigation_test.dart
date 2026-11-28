import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/app_store.dart';
import 'package:ub_transit_app/journey_session.dart';
import 'package:ub_transit_app/main.dart';
import 'package:ub_transit_app/map_source.dart';
import 'package:ub_transit_app/transit_bottom_navigation.dart';
import 'package:ub_transit_app/travel_store.dart';

const _capsuleKey = ValueKey('ios-nav-capsule');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'iOS shell selects every tab from a capsule above the home indicator',
    (tester) async {
      _setPhoneSize(tester, const Size(390, 844));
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
      final capsule = find.byKey(_capsuleKey);
      expect(capsule, findsOneWidget);
      final clip = tester.widget<ClipRRect>(capsule);
      expect(
        clip.borderRadius.resolve(TextDirection.ltr).topLeft.x,
        greaterThan(20),
      );
      final bounds = tester.getRect(capsule);
      expect(bounds.left, greaterThan(0));
      expect(bounds.right, lessThan(390));
      expect(bounds.bottom, lessThanOrEqualTo(844 - 34));
      expect(tester.getSize(tabBar).height, bar.height);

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

  testWidgets(
    'rounded iOS tab bar fits its Mongolian labels on a small phone',
    (tester) async {
      _setPhoneSize(tester, const Size(320, 720));
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: TransitBottomNavigation(
              english: false,
              selectedIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bounds = tester.getRect(find.byKey(_capsuleKey));
      final bar = tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar));
      for (final item in bar.items) {
        final label = find.text(item.label!);
        expect(label.hitTestable(), findsOneWidget);
        final labelBounds = tester.getRect(label);
        expect(labelBounds.top, greaterThanOrEqualTo(bounds.top));
        expect(labelBounds.bottom, lessThanOrEqualTo(bounds.bottom));
      }
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}

void _setPhoneSize(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(bottom: 34)
    ..viewPadding = const FakeViewPadding(bottom: 34);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}
