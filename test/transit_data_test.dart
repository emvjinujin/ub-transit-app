import 'package:flutter_test/flutter_test.dart';
import 'package:ub_transit_app/transit_data.dart';

void main() {
  group('demo route search', () {
    test('matches Mongolian stop names, route codes, case and whitespace', () {
      expect(searchRoutes(' Д:1 ').single.id, 'demo_1');
      expect(searchRoutes('сАпПоРо').map((route) => route.id), [
        'demo_1',
        'demo_4',
      ]);
      expect(searchRoutes('not a route'), isEmpty);
      expect(searchRoutes('  '), hasLength(demoRoutes.length));
    });

    test('stop IDs are unique and every route refers to known stops', () {
      expect(
        demoStops.map((stop) => stop.id).toSet(),
        hasLength(demoStops.length),
      );
      for (final route in demoRoutes) {
        expect(route.stopIds.toSet(), hasLength(route.stopIds.length));
        expect(route.minutesPerHop, greaterThan(0));
        for (final id in route.stopIds) {
          expect(stopById(id), isNotNull);
        }
      }
      expect(stopById('missing'), isNull);
    });
  });

  group('journey planning', () {
    test('direct journey uses only the requested forward segment', () {
      final trip = planJourneys('sapporo', 'sukhbaatar').first;
      expect(trip.legs, hasLength(1));
      expect(trip.legs.single.route.id, 'demo_1');
      expect(trip.legs.single.stopIds, [
        'sapporo',
        'baruun',
        'ikh_delguur',
        'sukhbaatar',
      ]);
      expect(trip.totalMinutes, 12);
    });

    test('reverse journey uses the actual reverse route', () {
      final trip = planJourneys('sapporo', 'dragon').first;
      expect(trip.legs.single.route.id, 'demo_4');
      expect(trip.totalMinutes, 5);
      expect(trip.legs.single.stopIds, ['sapporo', 'dragon']);
    });

    test('one transfer connects the legs and includes transfer time', () {
      final trip = planJourneys('dragon', 'zaisan').single;
      expect(trip.legs.map((leg) => leg.route.id), ['demo_1', 'demo_2']);
      expect(trip.legs.first.to.id, 'sukhbaatar');
      expect(trip.legs.last.from.id, 'sukhbaatar');
      expect(trip.legs.last.to.id, 'zaisan');
      expect(trip.totalMinutes, 16 + 15 + demoTransferMinutes);
    });

    test('equivalent transfer paths do not duplicate a direct journey', () {
      // Switching from Д:3 to Д:2 at the square repeats the same stop path.
      final plans = planJourneys('zaisan', 'muis');
      expect(plans, hasLength(1));
      expect(plans.single.legs, hasLength(1));
      expect(plans.single.legs.single.route.id, 'demo_3');
    });

    test('equivalent transfer paths retain the fastest combination', () {
      // Changing at the department store to Д:3 follows the same path as
      // changing at the square to Д:2, but takes longer.
      final trip = planJourneys('dragon', 'muis').single;
      expect(trip.legs.map((leg) => leg.route.id), ['demo_1', 'demo_2']);
      expect(trip.totalMinutes, 26);
    });

    test('unknown, empty and identical stop IDs produce no trips', () {
      expect(planJourneys('dragon', 'dragon'), isEmpty);
      expect(planJourneys('missing', 'dragon'), isEmpty);
      expect(planJourneys('dragon', 'missing'), isEmpty);
      expect(planJourneys('', 'dragon'), isEmpty);
    });

    test('all results are sorted, forward, connected and free of loops', () {
      for (final from in demoStops) {
        for (final to in demoStops) {
          final plans = planJourneys(from.id, to.id);
          final paths = <String>{};
          var previousMinutes = -1;
          for (final plan in plans) {
            expect(plan.totalMinutes, greaterThanOrEqualTo(previousMinutes));
            previousMinutes = plan.totalMinutes;
            expect(plan.legs.length, inInclusiveRange(1, 2));
            expect(plan.legs.first.from.id, from.id);
            expect(plan.legs.last.to.id, to.id);
            final path = <String>[];
            var ridingMinutes = 0;
            for (var i = 0; i < plan.legs.length; i++) {
              final leg = plan.legs[i];
              final start = leg.route.stopIds.indexOf(leg.from.id);
              final end = leg.route.stopIds.indexOf(leg.to.id);
              expect(end, greaterThan(start));
              expect(leg.stopIds, leg.route.stopIds.sublist(start, end + 1));
              expect(leg.minutes, (end - start) * leg.route.minutesPerHop);
              if (i > 0) {
                expect(plan.legs[i - 1].to.id, leg.from.id);
              }
              path.addAll(i == 0 ? leg.stopIds : leg.stopIds.skip(1));
              ridingMinutes += leg.minutes;
            }
            expect(path.toSet(), hasLength(path.length));
            expect(paths.add(path.join('|')), isTrue);
            expect(
              plan.totalMinutes,
              ridingMinutes + (plan.legs.length - 1) * demoTransferMinutes,
            );
          }
        }
      }
    });
  });

  test('model list values are defensive copies and cannot be changed', () {
    final ids = ['dragon', 'sapporo'];
    final route = TransitRoute(
      id: 'sample',
      code: 'Д:99',
      name: 'Sample',
      stopIds: ids,
      minutesPerHop: 4,
    );
    ids.clear();
    expect(route.stopIds, ['dragon', 'sapporo']);
    expect(() => route.stopIds.clear(), throwsUnsupportedError);
    expect(() => demoRoutes.first.stopIds.clear(), throwsUnsupportedError);
    final trip = planJourneys('dragon', 'sapporo').first;
    expect(() => trip.legs.clear(), throwsUnsupportedError);
    expect(() => trip.legs.single.stopIds.clear(), throwsUnsupportedError);
  });
}
