import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/journey_domain.dart';
import 'package:ub_transit_app/journey_session.dart';

JourneyEstimate _trip({bool transfer = false}) =>
    const SampleJourneyRepository()
        .find(
          transfer ? 'dragon' : 'sapporo',
          transfer ? 'zaisan' : 'sukhbaatar',
          departure: DateTime.utc(2026, 10, 29, 8),
        )
        .first;

Future<void> _finish(JourneySessionStore store) async {
  for (var events = 0; events < 100 && !store.completed; events++) {
    await store.advance();
  }
  expect(store.completed, isTrue, reason: 'Sample progress should terminate');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'manual steps count ridden hops and require an explicit get-off event',
    () async {
      final store = JourneySessionStore.forTesting();
      addTearDown(store.dispose);
      store.start(_trip());
      expect(store.currentStep!.kind, JourneyStepKind.walk);
      expect(store.stopsRemaining, 0);
      await store.advance();
      expect(store.currentStep!.kind, JourneyStepKind.wait);
      await store.advance();
      expect(store.currentStep!.kind, JourneyStepKind.ride);
      expect(store.rideStopIndex, 0);
      expect(store.stopsRemaining, 3);
      await store.advance();
      expect(store.rideStopIndex, 1);
      expect(store.stopsRemaining, 2);
      await store.advance();
      expect(store.stopsRemaining, 1);
      await store.advance();
      expect(store.stopsRemaining, 0);
      expect(store.currentStep!.kind, JourneyStepKind.ride);
      await store.advance();
      expect(store.currentStep!.kind, JourneyStepKind.walk);
      expect(store.completed, isFalse);
      await store.advance();
      expect(store.completed, isTrue);
      expect(store.currentStep, isNull);
      expect(await store.advance(), isFalse);
    },
  );

  test('transferring resets the position on the second bus', () async {
    final store = JourneySessionStore.forTesting();
    addTearDown(store.dispose);
    store.start(_trip(transfer: true));
    await store.advance();
    await store.advance();
    expect(store.stopsRemaining, 4);
    for (var index = 0; index < 4; index++) {
      await store.advance();
    }
    expect(store.stopsRemaining, 0);
    await store.advance();
    expect(store.currentStep!.kind, JourneyStepKind.transfer);
    expect(store.stopsRemaining, 0);
    await store.advance();
    expect(store.currentStep!.kind, JourneyStepKind.ride);
    expect(store.rideStopIndex, 0);
    expect(store.stopsRemaining, 3);
  });

  test(
    'history is opt-in and cancellation never records a completed journey',
    () async {
      final store = JourneySessionStore.forTesting();
      addTearDown(store.dispose);
      expect(store.historyEnabled, isFalse);
      store.start(_trip());
      await _finish(store);
      expect(store.history, isEmpty);
      expect(store.pendingHistoryCount, 0);
      await store.setHistoryEnabled(true);
      store.start(_trip());
      await store.advance();
      store.cancel();
      expect(store.active, isNull);
      expect(store.completed, isFalse);
      expect(store.history, isEmpty);
    },
  );

  test(
    'opted-in sample summary survives reload and completion is idempotent',
    () async {
      final store = await JourneySessionStore.load();
      addTearDown(store.dispose);
      await store.setHistoryEnabled(true);
      final trip = _trip();
      store.start(trip);
      await _finish(store);
      await store.advance();
      await store.retryHistorySave();
      expect(store.history.length, 1);
      final record = store.history.single;
      expect(record.originId, 'sapporo');
      expect(record.destinationId, 'sukhbaatar');
      expect(record.totalMinutes, trip.totalMinutes);
      expect(record.stopCount, 3);
      expect(record.transfers, 0);
      final reloaded = await JourneySessionStore.load();
      addTearDown(reloaded.dispose);
      expect(reloaded.historyEnabled, isTrue);
      expect(reloaded.history.single.id, record.id);
      expect(
        reloaded.active,
        isNull,
        reason: 'Active progress is session-only',
      );
      final state =
          jsonDecode(
                (await SharedPreferences.getInstance()).getString(
                  JourneySessionStore.storageKey,
                )!,
              )
              as Map;
      final summary = (state['history'] as List).single as Map;
      expect(summary.keys.toSet(), {
        'id',
        'originId',
        'destinationId',
        'completedAt',
        'totalMinutes',
        'stopCount',
        'transfers',
      });
      expect(() => store.history.clear(), throwsUnsupportedError);
    },
  );

  test(
    'failed completion stays pending and a retry records it only once',
    () async {
      var failWrites = false;
      final store = JourneySessionStore.forTesting(
        saveOverride: (_) async => !failWrites,
      );
      addTearDown(store.dispose);
      await store.setHistoryEnabled(true);
      failWrites = true;
      store.start(_trip());
      await _finish(store);
      expect(store.history, isEmpty);
      expect(store.pendingHistoryCount, 1);
      expect(store.saveError, isNotNull);
      expect(store.isSaving, isFalse);
      failWrites = false;
      expect(await store.retryHistorySave(), isTrue);
      expect(store.history.length, 1);
      expect(store.pendingHistoryCount, 0);
      expect(store.saveError, isNull);
      await store.retryHistorySave();
      expect(store.history.length, 1);
    },
  );

  test('new session preserves an earlier failed pending summary', () async {
    var failWrites = false;
    final store = JourneySessionStore.forTesting(
      saveOverride: (_) async => !failWrites,
    );
    addTearDown(store.dispose);
    await store.setHistoryEnabled(true);
    failWrites = true;
    store.start(_trip());
    await _finish(store);
    store.start(_trip(transfer: true));
    expect(store.pendingHistoryCount, 1);
    failWrites = false;
    await _finish(store);
    expect(store.history.length, 2);
    expect(store.history.map((item) => item.destinationId), [
      'zaisan',
      'sukhbaatar',
    ]);
    expect(store.pendingHistoryCount, 0);
  });

  test(
    'failed disable keeps stored summaries, successful disable deletes them',
    () async {
      var failWrites = false;
      final store = JourneySessionStore.forTesting(
        saveOverride: (_) async => !failWrites,
      );
      addTearDown(store.dispose);
      await store.setHistoryEnabled(true);
      store.start(_trip());
      await _finish(store);
      failWrites = true;
      expect(await store.setHistoryEnabled(false), isFalse);
      expect(store.historyEnabled, isTrue);
      expect(store.history.length, 1);
      failWrites = false;
      expect(await store.setHistoryEnabled(false), isTrue);
      expect(store.historyEnabled, isFalse);
      expect(store.history, isEmpty);
    },
  );

  test('clear persists deletion while keeping opt-in preference', () async {
    final store = await JourneySessionStore.load();
    addTearDown(store.dispose);
    await store.setHistoryEnabled(true);
    store.start(_trip());
    await _finish(store);
    expect(await store.clearHistory(), isTrue);
    expect(store.history, isEmpty);
    final reloaded = await JourneySessionStore.load();
    addTearDown(reloaded.dispose);
    expect(reloaded.historyEnabled, isTrue);
    expect(reloaded.history, isEmpty);
  });

  test(
    'concurrent completion taps cannot duplicate a pending storage write',
    () async {
      Completer<bool>? pending;
      final store = JourneySessionStore.forTesting(
        saveOverride: (_) => pending?.future ?? Future.value(true),
      );
      addTearDown(store.dispose);
      await store.setHistoryEnabled(true);
      store.start(_trip());
      while (store.stepIndex < store.active!.steps.length - 1) {
        await store.advance();
      }
      pending = Completer<bool>();
      final finish = store.advance();
      expect(store.completed, isTrue);
      expect(store.isSaving, isTrue);
      expect(await store.advance(), isFalse);
      expect(await store.retryHistorySave(), isFalse);
      pending.complete(true);
      await finish;
      expect(store.history.length, 1);
    },
  );

  test('history keeps the newest 30 summaries', () async {
    final store = JourneySessionStore.forTesting();
    addTearDown(store.dispose);
    await store.setHistoryEnabled(true);
    for (var index = 0; index < 31; index++) {
      store.start(_trip());
      await _finish(store);
    }
    expect(store.history.length, JourneySessionStore.maximumHistory);
    expect(store.history.map((item) => item.id).toSet().length, 30);
  });

  test(
    'corrupt storage reports an error without silently rewriting its bytes',
    () async {
      SharedPreferences.setMockInitialValues({
        JourneySessionStore.storageKey: '{broken',
      });
      final store = await JourneySessionStore.load();
      addTearDown(store.dispose);
      expect(store.saveError, isNotNull);
      expect(store.historyEnabled, isFalse);
      expect(store.history, isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getString(
          JourneySessionStore.storageKey,
        ),
        '{broken',
      );
    },
  );
}
