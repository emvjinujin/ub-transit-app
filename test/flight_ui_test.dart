import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/flight_ui.dart';
import 'package:ub_transit_app/travel_data.dart';
import 'package:ub_transit_app/travel_journey_pages.dart';
import 'package:ub_transit_app/travel_search.dart';
import 'package:ub_transit_app/travel_store.dart';
import 'package:ub_transit_app/travel_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('flight filter only shows sample flights', (tester) async {
    _sizePhone(tester);
    final store = await _loadStore(english: true);
    final search = _search();
    search.setMode(null);
    await tester.pumpWidget(
      _app(TravelJourneysPage(store: store, search: search)),
    );
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Flight'));

    expect(search.mode, TravelMode.flight);
    expect(search.results, isNotEmpty);
    expect(
      search.results.every((journey) => journey.mode == TravelMode.flight),
      isTrue,
    );
    await _reveal(tester, find.byType(FlightSearchHeader));
    expect(find.text('Plan your next flight'), findsOneWidget);
    for (final journey in search.results) {
      await _reveal(tester, find.byKey(ValueKey('flight-card-${journey.id}')));
      expect(find.byKey(ValueKey('flight-card-${journey.id}')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty flight search resets without losing flight mode or date', (
    tester,
  ) async {
    _sizePhone(tester);
    final store = await _loadStore(english: true);
    final search = _search(destination: 'darkhan');
    final selectedDate = search.date;
    await tester.pumpWidget(
      _app(TravelJourneysPage(store: store, search: search)),
    );
    await tester.pumpAndSettle();

    await _reveal(tester, find.text('No sample flights found'));
    expect(find.byType(FlightJourneyCard), findsNothing);
    await _tapVisible(tester, find.text('Explore sample flights'));

    expect(search.mode, TravelMode.flight);
    expect(search.originId, 'ub');
    expect(search.destinationId, isNull);
    expect(search.date, selectedDate);
    expect(
      search.results.every((journey) => journey.mode == TravelMode.flight),
      isTrue,
    );
    expect(search.results, hasLength(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'editing the destination keeps the flight filter and chosen date',
    (tester) async {
      _sizePhone(tester);
      final store = await _loadStore(english: true);
      final search = _search(destination: 'dalanzadgad');
      final selectedDate = search.date;
      await tester.pumpWidget(
        _app(TravelJourneysPage(store: store, search: search)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('flight-edit-search')),
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Murun').last);
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('See travel options'));

      expect(search.mode, TravelMode.flight);
      expect(search.destinationId, 'murun');
      expect(search.date, selectedDate);
      expect(search.results.map((journey) => journey.id), ['ub_murun_flight']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a flight can be saved and opened with its selected schedule', (
    tester,
  ) async {
    _sizePhone(tester);
    final store = await _loadStore(english: true);
    final search = _search(destination: 'murun');
    const journeyId = 'ub_murun_flight';
    await tester.pumpWidget(
      _app(TravelJourneysPage(store: store, search: search)),
    );
    await tester.pumpAndSettle();

    final save = find.byKey(const ValueKey('flight-save-$journeyId'));
    await _tapVisible(tester, save);
    expect(store.savedJourneyIds, contains(journeyId));
    expect(tester.widget<IconButton>(save).isSelected, isTrue);
    expect(find.byType(TravelJourneyDetailPage), findsNothing);
    final reloaded = await _loadStore(english: true);
    expect(reloaded.savedJourneyIds, contains(journeyId));

    await _tapVisible(tester, find.text('View flight details'));
    final detail = tester.widget<TravelJourneyDetailPage>(
      find.byType(TravelJourneyDetailPage),
    );
    expect(detail.journey.id, journeyId);
    expect(detail.date, search.date);
    expect(find.text('Flight details'), findsOneWidget);
    await _reveal(tester, find.byType(FlightSchedule));
    final schedule = find.byType(FlightSchedule);
    expect(
      find.descendant(of: schedule, matching: find.text('10:00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: schedule, matching: find.text('11:35')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: schedule,
        matching: find.text(travelDateLabel(search.date, true)),
      ),
      findsNWidgets(2),
    );

    await _tapVisible(tester, find.text('Remove from saved'));
    expect(store.savedJourneyIds, isNot(contains(journeyId)));
    expect(find.text('Save journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final english in [false, true]) {
    testWidgets(
      'flight results and details fit 320px with larger ${english ? 'English' : 'Mongolian'} text',
      (tester) async {
        _sizePhone(tester, width: 320, height: 720);
        final store = await _loadStore(english: english);
        final search = _search(destination: 'olgii');
        await tester.pumpWidget(
          _app(
            TravelJourneysPage(store: store, search: search),
            textScale: 1.5,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await _reveal(
          tester,
          find.byKey(const ValueKey('flight-save-ub_olgii_flight')),
        );
        expect(tester.takeException(), isNull);
        await _tapVisible(
          tester,
          find.text(english ? 'View flight details' : 'Дэлгэрэнгүй харах'),
        );
        expect(
          find.text(english ? 'Flight details' : 'Нислэгийн дэлгэрэнгүй'),
          findsOneWidget,
        );
        await _reveal(tester, find.byType(FlightSchedule));
        expect(
          find.text(travelDateLabel(search.date, english)),
          findsNWidgets(2),
        );
        expect(find.text('12:15'), findsOneWidget);
        expect(find.text('14:45'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _reveal(
          tester,
          find.text(english ? 'Before you fly' : 'Нисэхээсээ өмнө'),
        );
        await _reveal(
          tester,
          find.text(
            english ? 'Visit operator website' : 'Операторын сайт үзэх',
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('flight schedule carries overnight arrival into the next year', (
    tester,
  ) async {
    _sizePhone(tester, width: 320, height: 720);
    const overnight = TravelJourney(
      id: 'overnight-test-flight',
      originId: 'ub',
      destinationId: 'murun',
      mode: TravelMode.flight,
      departureMinutes: 23 * 60 + 40,
      durationMinutes: 95,
      price: 290000,
      operatorMn: 'Нислэг · жишээ',
      operatorEn: 'Sample flight',
      noteMn: 'Жишээ өгөгдөл',
      noteEn: 'Sample data',
    );
    await tester.pumpWidget(
      _app(
        ListView(
          padding: const EdgeInsets.all(20),
          children: [
            FlightSchedule(
              journey: overnight,
              english: true,
              date: DateTime(2026, 12, 31),
            ),
          ],
        ),
        textScale: 1.5,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('23:40'), findsOneWidget);
    expect(find.text('01:15'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    expect(find.text('31 Dec, 2026'), findsOneWidget);
    expect(find.text('1 Jan, 2027'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<TravelStore> _loadStore({required bool english}) async {
  final store = await TravelStore.load();
  addTearDown(store.dispose);
  if (store.english != english) await store.setEnglish(english);
  return store;
}

TravelSearch _search({String? destination}) {
  final search = TravelSearch()
    ..configure(
      originId: 'ub',
      destinationId: destination,
      mode: TravelMode.flight,
      date: DateTime(2027, 1, 14),
    );
  addTearDown(search.dispose);
  return search;
}

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
  theme: ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: travelBlue,
      primary: travelBlue,
      surface: travelCream,
    ),
    scaffoldBackgroundColor: travelCream,
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void _sizePhone(
  WidgetTester tester, {
  double width = 430,
  double height = 932,
}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  // Changing filters can rebuild a taller header above the retained scroll
  // position. Search from the top when its lazily built child is not mounted.
  if (finder.evaluate().isEmpty) {
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    scrollable.position.jumpTo(scrollable.position.minScrollExtent);
    await tester.pump();
  }
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 30,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await _reveal(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
