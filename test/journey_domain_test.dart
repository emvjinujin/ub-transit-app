import 'package:flutter_test/flutter_test.dart';
import 'package:ub_transit_app/journey_domain.dart';
import 'package:ub_transit_app/transit_data.dart';

void main() {
  final departure = DateTime.utc(2026, 10, 29, 8);
  const repository = SampleJourneyRepository();

  test(
    'sample implementations can be consumed through repository interfaces',
    () {
      const JourneyRepository journeys = SampleJourneyRepository();
      const TrafficRepository traffic = SampleTrafficRepository();
      expect(
        journeys.find('dragon', 'sapporo', departure: departure),
        isNotEmpty,
      );
      expect(traffic.factor(DateTime.monday, 8), greaterThan(0));
      expect(traffic.duration(20, DateTime.monday, 8), greaterThan(0));
      expect(traffic.hourlyDurations(20, DateTime.monday), hasLength(24));
    },
  );

  group('sample journey estimates', () {
    test('counts only ordered ridden stops and includes access steps', () {
      final trip = repository
          .find('sapporo', 'sukhbaatar', departure: departure)
          .first;
      expect(trip.stopCount, 3);
      expect(trip.transfers, 0);
      expect(trip.walkingMinutes, 7);
      expect(trip.walkingMeters, 400);
      expect(trip.waitingMinutes, 6);
      expect(trip.ridingMinutes, 12);
      expect(trip.transferMinutes, 0);
      expect(trip.totalMinutes, 25);
      expect(trip.arrival, departure.add(const Duration(minutes: 25)));
      final ride = trip.steps.singleWhere(
        (step) => step.kind == JourneyStepKind.ride,
      );
      expect(ride.stopIds, ['sapporo', 'baruun', 'ikh_delguur', 'sukhbaatar']);
      expect(ride.fromStopId, 'sapporo');
      expect(ride.toStopId, 'sukhbaatar');
      expect(ride.routeCode, 'Д:1');
    });

    test('transfer time is included once in the total', () {
      final trip = repository
          .find('dragon', 'zaisan', departure: departure)
          .single;
      expect(trip.plan.totalMinutes, 36);
      expect(trip.ridingMinutes, 31);
      expect(trip.transferMinutes, 5);
      expect(trip.waitingMinutes, 6);
      expect(trip.walkingMinutes, 7);
      expect(trip.totalMinutes, 49);
      expect(trip.stopCount, 7);
      expect(trip.transfers, 1);
      expect(trip.steps.map((step) => step.kind), [
        JourneyStepKind.walk,
        JourneyStepKind.wait,
        JourneyStepKind.ride,
        JourneyStepKind.transfer,
        JourneyStepKind.ride,
        JourneyStepKind.walk,
      ]);
      final transfer = trip.steps.singleWhere(
        (step) => step.kind == JourneyStepKind.transfer,
      );
      expect(transfer.fromStopId, 'sukhbaatar');
      expect(transfer.toStopId, 'sukhbaatar');
      expect(
        trip.totalMinutes,
        trip.steps.fold<int>(0, (sum, step) => sum + step.minutes),
      );
      expect(trip.totalMinutes, isNot(trip.plan.totalMinutes + 18));
    });

    test('arrival crosses midnight using the summed elapsed duration', () {
      final trip = repository
          .find(
            'sapporo',
            'sukhbaatar',
            departure: DateTime.utc(2026, 10, 29, 23, 50),
          )
          .first;
      expect(trip.arrival, DateTime.utc(2026, 10, 30, 0, 15));
    });

    test('same, unknown and empty stop IDs produce no journey', () {
      for (final ids in [
        ['dragon', 'dragon'],
        ['missing', 'dragon'],
        ['dragon', 'missing'],
        ['', 'dragon'],
        ['dragon', ''],
      ]) {
        expect(repository.find(ids[0], ids[1], departure: departure), isEmpty);
      }
    });

    test('empty manually supplied plan has zero hops and transfers', () {
      final trip = JourneyEstimate(
        plan: JourneyPlan(legs: [], totalMinutes: 0),
        departure: departure,
        steps: [],
        fare: const FareQuote(
          amount: null,
          demonstration: false,
          source: 'Unverified tariff',
        ),
      );
      expect(trip.totalMinutes, 0);
      expect(trip.stopCount, 0);
      expect(trip.transfers, 0);
      expect(trip.arrival, departure);
    });

    test('step lists are defensive immutable copies', () {
      final ids = ['dragon', 'sapporo'];
      final step = JourneyStep(
        kind: JourneyStepKind.ride,
        minutes: 4,
        stopIds: ids,
      );
      ids.clear();
      expect(step.stopIds, ['dragon', 'sapporo']);
      expect(() => step.stopIds.clear(), throwsUnsupportedError);
      final inputSteps = [step];
      final trip = JourneyEstimate(
        plan: planJourneys('dragon', 'sapporo').first,
        departure: departure,
        steps: inputSteps,
        fare: const FareQuote(
          amount: null,
          demonstration: false,
          source: 'Unverified tariff',
        ),
      );
      inputSteps.clear();
      expect(trip.totalMinutes, 4);
      expect(() => trip.steps.clear(), throwsUnsupportedError);
      expect(
        () =>
            repository.find('dragon', 'sapporo', departure: departure).clear(),
        throwsUnsupportedError,
      );
    });

    test('negative step time and distance are rejected', () {
      expect(
        () => JourneyStep(kind: JourneyStepKind.walk, minutes: -1),
        throwsRangeError,
      );
      expect(
        () => JourneyStep(
          kind: JourneyStepKind.walk,
          minutes: 1,
          distanceMeters: -1,
        ),
        throwsRangeError,
      );
    });
  });

  group('fares', () {
    test('default tariff stays unavailable instead of inventing a fare', () {
      final fare = repository
          .find('dragon', 'sapporo', departure: departure)
          .first
          .fare;
      expect(fare.amount, isNull);
      expect(fare.available, isFalse);
      expect(fare.demonstration, isFalse);
      expect(fare.source, 'Unverified tariff');
    });

    test(
      'configurable fixture charges per boarding and marks demonstration',
      () {
        final priced = SampleJourneyRepository(
          fareService: DemoFareService(farePerBoarding: 2300),
        );
        final direct = priced
            .find('dragon', 'sapporo', departure: departure)
            .first
            .fare;
        final transfer = priced
            .find('dragon', 'zaisan', departure: departure)
            .single
            .fare;
        expect(direct.amount, 2300);
        expect(transfer.amount, 4600);
        expect(transfer.available, isTrue);
        expect(transfer.demonstration, isTrue);
        expect(transfer.source.toLowerCase(), contains('demonstration'));
      },
    );

    test(
      'zero demonstration fare is available, negative price is rejected',
      () {
        final plan = planJourneys('dragon', 'sapporo').first;
        final fare = DemoFareService(farePerBoarding: 0).quote(plan);
        expect(fare.amount, 0);
        expect(fare.available, isTrue);
        expect(() => DemoFareService(farePerBoarding: -1), throwsArgumentError);
      },
    );
  });

  group('ranking', () {
    test('fastest ranks summed step durations without changing the input', () {
      final slow = _rankingFixture(totalMinutes: 40);
      final fast = _rankingFixture(totalMinutes: 15);
      final input = [slow, fast];
      final result = rankJourneys(input, RoutePriority.fastest);
      expect(result, [fast, slow]);
      expect(input, [slow, fast]);
      expect(() => result.clear(), throwsUnsupportedError);
    });

    test('fewest transfers precedes elapsed time', () {
      final direct = _rankingFixture(totalMinutes: 40);
      final transfer = _rankingFixture(totalMinutes: 15, transfers: 1);
      expect(rankJourneys([transfer, direct], RoutePriority.fewestTransfers), [
        direct,
        transfer,
      ]);
    });

    test('least walking uses distance, then the shortest total', () {
      final far = _rankingFixture(totalMinutes: 10, walkingMeters: 600);
      final nearSlow = _rankingFixture(totalMinutes: 30, walkingMeters: 200);
      final nearFast = _rankingFixture(totalMinutes: 20, walkingMeters: 200);
      expect(
        rankJourneys([far, nearSlow, nearFast], RoutePriority.leastWalking),
        [nearFast, nearSlow, far],
      );
    });

    test('lowest cost keeps unknown tariffs after every available price', () {
      final unknownFast = _rankingFixture(totalMinutes: 10);
      final paid = _rankingFixture(totalMinutes: 40, amount: 2300);
      final free = _rankingFixture(totalMinutes: 50, amount: 0);
      final unknownSlow = _rankingFixture(totalMinutes: 20);
      expect(
        rankJourneys([
          unknownSlow,
          paid,
          unknownFast,
          free,
        ], RoutePriority.lowestCost),
        [free, paid, unknownFast, unknownSlow],
      );
    });

    test('primary ties use shortest time and exact ties remain stable', () {
      final first = _rankingFixture(totalMinutes: 20, amount: 1000);
      final second = _rankingFixture(totalMinutes: 20, amount: 1000);
      final quicker = _rankingFixture(totalMinutes: 10, amount: 1000);
      for (final priority in RoutePriority.values) {
        expect(rankJourneys([first, second, quicker], priority), [
          quicker,
          first,
          second,
        ]);
      }
      expect(rankJourneys([], RoutePriority.fastest), isEmpty);
    });
  });

  group('synthetic traffic', () {
    const traffic = SampleTrafficRepository();

    test('weekday morning and evening windows are synthetic peaks', () {
      for (final hour in [7, 8, 9, 17, 18, 19]) {
        expect(
          traffic.factor(DateTime.monday, hour),
          greaterThan(traffic.factor(DateTime.monday, 12)),
        );
      }
      expect(
        traffic.factor(DateTime.monday, 8),
        traffic.factor(DateTime.friday, 8),
      );
      expect(
        traffic.factor(DateTime.saturday, 8),
        lessThan(traffic.factor(DateTime.monday, 8)),
      );
      expect(
        traffic.factor(DateTime.saturday, 12),
        traffic.factor(DateTime.sunday, 12),
      );
    });

    test('duration scaling and all 24 hours are deterministic', () {
      final values = traffic.hourlyDurations(60, DateTime.tuesday);
      expect(values, hasLength(24));
      expect(values, traffic.hourlyDurations(60, DateTime.tuesday));
      for (var hour = 0; hour < 24; hour++) {
        expect(
          values[hour],
          (60 * traffic.factor(DateTime.tuesday, hour)).round(),
        );
        expect(values[hour], traffic.duration(60, DateTime.tuesday, hour));
      }
      expect(traffic.hourlyDurations(0, DateTime.sunday), everyElement(0));
      expect(() => values.clear(), throwsUnsupportedError);
    });

    test('weekday, hour and base duration bounds are validated', () {
      for (final weekday in [0, 8]) {
        expect(() => traffic.factor(weekday, 8), throwsRangeError);
        expect(() => traffic.duration(20, weekday, 8), throwsRangeError);
        expect(() => traffic.hourlyDurations(20, weekday), throwsRangeError);
      }
      for (final hour in [-1, 24]) {
        expect(() => traffic.factor(DateTime.monday, hour), throwsRangeError);
        expect(
          () => traffic.duration(0, DateTime.monday, hour),
          throwsRangeError,
        );
      }
      expect(() => traffic.duration(-1, DateTime.monday, 8), throwsRangeError);
      expect(
        () => traffic.hourlyDurations(-1, DateTime.monday),
        throwsRangeError,
      );
    });
  });
}

/// Isolate ranking policy with custom step totals instead of depending on the
/// fixture network's relative journey durations or any real transport data.
JourneyEstimate _rankingFixture({
  required int totalMinutes,
  int walkingMeters = 0,
  int transfers = 0,
  int? amount,
}) => JourneyEstimate(
  plan: transfers == 0
      ? planJourneys('dragon', 'sapporo').first
      : planJourneys('dragon', 'zaisan').single,
  departure: DateTime.utc(2026, 10, 29, 8),
  steps: [
    if (walkingMeters > 0)
      JourneyStep(
        kind: JourneyStepKind.walk,
        minutes: 2,
        distanceMeters: walkingMeters,
      ),
    if (transfers > 0) JourneyStep(kind: JourneyStepKind.transfer, minutes: 5),
    JourneyStep(
      kind: JourneyStepKind.ride,
      minutes:
          totalMinutes - (walkingMeters > 0 ? 2 : 0) - (transfers > 0 ? 5 : 0),
    ),
  ],
  fare: FareQuote(
    amount: amount,
    demonstration: amount != null,
    source: amount == null ? 'Unverified tariff' : 'Ranking fixture fare',
  ),
);
