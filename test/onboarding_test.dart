import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/onboarding_gate.dart';
import 'package:ub_transit_app/onboarding_page.dart';
import 'package:ub_transit_app/onboarding_store.dart';
import 'package:ub_transit_app/travel_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('completed first launch persists and bypasses the introduction', (
    tester,
  ) async {
    _sizePhone(tester);
    final first = await _loadOnboarding();
    expect(first.completed, isFalse);
    expect(await first.complete(), isTrue);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(OnboardingStore.storageKey), isTrue);
    final reloaded = await _loadOnboarding();
    final travel = await _loadTravel();
    expect(reloaded.completed, isTrue);
    await tester.pumpWidget(_gateApp(reloaded, travel));
    expect(find.byKey(_destinationKey), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('three introduction pages lead to the app after completion', (
    tester,
  ) async {
    _sizePhone(tester);
    final onboarding = await _loadOnboarding();
    final travel = await _loadTravel();
    await tester.pumpWidget(_gateApp(onboarding, travel));
    expect(find.byKey(_destinationKey), findsNothing);
    _expectVisiblePage(0);

    await _tapVisible(tester, _next);
    _expectVisiblePage(1);
    expect(onboarding.completed, isFalse);
    expect(find.byKey(_destinationKey), findsNothing);

    await _tapVisible(tester, _next);
    _expectVisiblePage(2);
    expect(find.text('Эхлэх'), findsOneWidget);
    expect(onboarding.completed, isFalse);

    await _tapVisible(tester, _next);
    expect(onboarding.completed, isTrue);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.byKey(_destinationKey), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'selected English is used immediately and persists on completion',
    (tester) async {
      _sizePhone(tester);
      final onboarding = await _loadOnboarding();
      final travel = await _loadTravel();
      await tester.pumpWidget(_gateApp(onboarding, travel));
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('onboarding-language')),
      );
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const ValueKey('onboarding-skip')));
      expect(travel.english, isTrue);
      expect(onboarding.completed, isTrue);
      expect(find.byKey(_destinationKey), findsOneWidget);

      final reloadedTravel = await _loadTravel();
      final reloadedOnboarding = await _loadOnboarding();
      expect(reloadedTravel.english, isTrue);
      expect(reloadedOnboarding.completed, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('skip finishes the introduction from its first page', (
    tester,
  ) async {
    _sizePhone(tester);
    final onboarding = await _loadOnboarding();
    final travel = await _loadTravel();
    await tester.pumpWidget(_gateApp(onboarding, travel));
    _expectVisiblePage(0);
    await _tapVisible(tester, find.byKey(const ValueKey('onboarding-skip')));
    expect(onboarding.completed, isTrue);
    expect(travel.english, isFalse);
    expect(find.byKey(_destinationKey), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed completion stays visible and can be retried', (
    tester,
  ) async {
    _sizePhone(tester);
    final completedLanguages = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingPage(
          english: true,
          onComplete: (english) async {
            completedLanguages.add(english);
            return completedLanguages.length > 1;
          },
        ),
      ),
    );
    await _tapVisible(tester, _next);
    await _tapVisible(tester, _next);
    _expectVisiblePage(2);
    await _tapVisible(tester, _next);
    expect(completedLanguages, [true]);
    expect(
      find.text('Could not save your preferences. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Get started'), findsOneWidget);

    await _tapVisible(tester, _next);
    expect(completedLanguages, [true, true]);
    expect(
      find.text('Could not save your preferences. Please try again.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('all pages can finish at 320px with larger Mongolian text', (
    tester,
  ) async {
    _sizePhone(tester, width: 320, height: 720);
    final onboarding = await _loadOnboarding();
    final travel = await _loadTravel();
    await tester.pumpWidget(_gateApp(onboarding, travel, textScale: 1.5));
    for (var page = 0; page < 3; page++) {
      _expectVisiblePage(page);
      expect(tester.takeException(), isNull);
      await _tapVisible(tester, _next);
      expect(tester.takeException(), isNull);
    }
    expect(onboarding.completed, isTrue);
    expect(find.byKey(_destinationKey), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

const _destinationKey = ValueKey('onboarding-test-destination');
Finder get _next => find.byKey(const ValueKey('onboarding-next'));

Widget _gateApp(
  OnboardingStore onboarding,
  TravelStore travel, {
  double textScale = 1,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: OnboardingGate(
    store: onboarding,
    travelStore: travel,
    child: const Scaffold(
      body: Center(child: Text('Travel app', key: _destinationKey)),
    ),
  ),
);

Future<OnboardingStore> _loadOnboarding() async {
  final store = await OnboardingStore.load();
  addTearDown(store.dispose);
  return store;
}

Future<TravelStore> _loadTravel() async {
  final store = await TravelStore.load();
  addTearDown(store.dispose);
  return store;
}

void _expectVisiblePage(int index) => expect(
  find.byKey(ValueKey('onboarding-page-$index')).hitTestable(),
  findsOneWidget,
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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
