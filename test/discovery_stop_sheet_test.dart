import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/discovery_data.dart';
import 'package:ub_transit_app/discovery_page.dart';
import 'package:ub_transit_app/travel_store.dart';

void main() {
  testWidgets(
    'stop shortcut sets the origin and the sheet fits enlarged text',
    (tester) async {
      tester.view
        ..physicalSize = const Size(320, 720)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final store = await TravelStore.load();
      addTearDown(store.dispose);
      final stop = discoveryPlaceById('sukhbaatar')!;
      (String, String)? selectedRoute;

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDiscoveryPlaceDetails(
                  context,
                  place: stop,
                  store: store,
                  onCityDirections: (from, to) => selectedRoute = (from, to),
                  onIntercity: (_) => fail('Opened an intercity route'),
                ),
                child: const Text('Буудал нээх'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Буудал нээх'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final fromHere = find.byKey(const ValueKey('discovery-stop-from'));
      await tester.ensureVisible(fromHere);
      await tester.pumpAndSettle();
      await tester.tap(fromHere);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final compare = find.text('Жишээ замуудыг харьцуулах');
      await tester.ensureVisible(compare);
      await tester.pumpAndSettle();
      await tester.tap(compare);
      await tester.pumpAndSettle();
      expect(selectedRoute, ('sukhbaatar', 'dragon'));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
