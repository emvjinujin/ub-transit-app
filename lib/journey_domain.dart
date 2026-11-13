import 'transit_data.dart';

enum JourneyStepKind { walk, wait, ride, transfer }

class JourneyStep {
  JourneyStep({
    required this.kind,
    required this.minutes,
    this.distanceMeters = 0,
    this.fromStopId,
    this.toStopId,
    this.routeCode,
    List<String> stopIds = const [],
  }) : stopIds = List<String>.unmodifiable(stopIds) {
    if (minutes < 0) throw RangeError.value(minutes, 'minutes');
    if (distanceMeters < 0) {
      throw RangeError.value(distanceMeters, 'distanceMeters');
    }
  }

  final JourneyStepKind kind;
  final int minutes;
  final int distanceMeters;
  final String? fromStopId;
  final String? toStopId;
  final String? routeCode;
  final List<String> stopIds;
}

class FareQuote {
  const FareQuote({
    required this.amount,
    required this.demonstration,
    required this.source,
  });

  final int? amount;
  final bool demonstration;
  final String source;

  bool get available => amount != null;
}

abstract class FareService {
  const FareService();

  FareQuote quote(JourneyPlan plan);
}

class UnavailableFareService extends FareService {
  const UnavailableFareService();

  @override
  FareQuote quote(JourneyPlan plan) => const FareQuote(
    amount: null,
    demonstration: false,
    source: 'Unverified tariff',
  );
}

/// A configurable fixture price, never an official transport tariff.
class DemoFareService extends FareService {
  DemoFareService({required this.farePerBoarding}) {
    if (farePerBoarding < 0) {
      throw RangeError.value(farePerBoarding, 'farePerBoarding');
    }
  }

  final int farePerBoarding;

  @override
  FareQuote quote(JourneyPlan plan) => FareQuote(
    amount: plan.legs.length * farePerBoarding,
    demonstration: true,
    source: 'Configurable demonstration fare per boarding',
  );
}

class JourneyEstimate {
  JourneyEstimate({
    required this.plan,
    required this.departure,
    required List<JourneyStep> steps,
    required this.fare,
  }) : steps = List<JourneyStep>.unmodifiable(steps);

  final JourneyPlan plan;
  final DateTime departure;
  final List<JourneyStep> steps;
  final FareQuote fare;

  /// Step totals already include transfers; [JourneyPlan.totalMinutes] must
  /// not be added again because that value also includes transfer time.
  int get totalMinutes => steps.fold(0, (sum, step) => sum + step.minutes);

  int get walkingMinutes => _minutesFor(JourneyStepKind.walk);
  int get waitingMinutes => _minutesFor(JourneyStepKind.wait);
  int get ridingMinutes => _minutesFor(JourneyStepKind.ride);
  int get transferMinutes => _minutesFor(JourneyStepKind.transfer);

  int get walkingMeters => steps
      .where((step) => step.kind == JourneyStepKind.walk)
      .fold(0, (sum, step) => sum + step.distanceMeters);

  /// Count ridden hops in each ordered leg, not all stops in its full route.
  int get stopCount => plan.legs.fold(
    0,
    (sum, leg) => sum + (leg.stopIds.isEmpty ? 0 : leg.stopIds.length - 1),
  );

  int get transfers => plan.legs.isEmpty ? 0 : plan.legs.length - 1;

  DateTime get arrival => departure.add(Duration(minutes: totalMinutes));

  int _minutesFor(JourneyStepKind kind) => steps
      .where((step) => step.kind == kind)
      .fold(0, (sum, step) => sum + step.minutes);
}

abstract class JourneyRepository {
  const JourneyRepository();

  List<JourneyEstimate> find(
    String originId,
    String destinationId, {
    required DateTime departure,
  });
}

/// Offline fixture journeys. Walking, waiting and transfer steps are synthetic;
/// they are not road routing, live arrivals or measured walking directions.
class SampleJourneyRepository extends JourneyRepository {
  const SampleJourneyRepository({
    this.fareService = const UnavailableFareService(),
  });

  final FareService fareService;

  @override
  List<JourneyEstimate> find(
    String originId,
    String destinationId, {
    required DateTime departure,
  }) => List<JourneyEstimate>.unmodifiable([
    for (final plan in planJourneys(originId, destinationId))
      JourneyEstimate(
        plan: plan,
        departure: departure,
        fare: fareService.quote(plan),
        steps: [
          JourneyStep(
            kind: JourneyStepKind.walk,
            minutes: 4,
            distanceMeters: 250,
            toStopId: plan.legs.first.from.id,
          ),
          JourneyStep(
            kind: JourneyStepKind.wait,
            minutes: 6,
            fromStopId: plan.legs.first.from.id,
            toStopId: plan.legs.first.from.id,
          ),
          for (var index = 0; index < plan.legs.length; index++) ...[
            if (index > 0)
              JourneyStep(
                kind: JourneyStepKind.transfer,
                minutes: demoTransferMinutes,
                fromStopId: plan.legs[index - 1].to.id,
                toStopId: plan.legs[index].from.id,
              ),
            JourneyStep(
              kind: JourneyStepKind.ride,
              minutes: plan.legs[index].minutes,
              fromStopId: plan.legs[index].from.id,
              toStopId: plan.legs[index].to.id,
              routeCode: plan.legs[index].route.code,
              stopIds: plan.legs[index].stopIds,
            ),
          ],
          JourneyStep(
            kind: JourneyStepKind.walk,
            minutes: 3,
            distanceMeters: 150,
            fromStopId: plan.legs.last.to.id,
          ),
        ],
      ),
  ]);
}

enum RoutePriority { fastest, fewestTransfers, leastWalking, lowestCost }

/// Return a new ranked list. Distance defines least walking; elapsed minutes
/// break primary ties, and exact ties retain the caller's original order.
List<JourneyEstimate> rankJourneys(
  List<JourneyEstimate> journeys,
  RoutePriority priority,
) {
  final indexed = journeys.asMap().entries.toList();
  indexed.sort((left, right) {
    final a = left.value;
    final b = right.value;
    final primary = switch (priority) {
      RoutePriority.fastest => a.totalMinutes.compareTo(b.totalMinutes),
      RoutePriority.fewestTransfers => a.transfers.compareTo(b.transfers),
      RoutePriority.leastWalking => a.walkingMeters.compareTo(b.walkingMeters),
      RoutePriority.lowestCost => _compareFares(a.fare, b.fare),
    };
    if (primary != 0) return primary;
    final shortest = a.totalMinutes.compareTo(b.totalMinutes);
    return shortest != 0 ? shortest : left.key.compareTo(right.key);
  });
  return List<JourneyEstimate>.unmodifiable(
    indexed.map((entry) => entry.value),
  );
}

int _compareFares(FareQuote a, FareQuote b) {
  final left = a.amount;
  final right = b.amount;
  if (left == null) return right == null ? 0 : 1;
  if (right == null) return -1;
  return left.compareTo(right);
}

abstract class TrafficRepository {
  const TrafficRepository();

  double factor(int weekday, int hour);
  int duration(int baseMinutes, int weekday, int hour);
  List<int> hourlyDurations(int baseMinutes, int weekday);
}

/// Deterministic synthetic congestion fixture. Factors are illustrative only:
/// no live traffic, trained model, forecast accuracy or measured data is used.
class SampleTrafficRepository extends TrafficRepository {
  const SampleTrafficRepository();

  @override
  double factor(int weekday, int hour) {
    _validateWeekday(weekday);
    if (hour < 0 || hour > 23) throw RangeError.range(hour, 0, 23, 'hour');
    if (weekday >= DateTime.saturday) {
      if (hour >= 10 && hour <= 17) return 1.15;
      if (hour >= 18 && hour <= 20) return 1.1;
      return 0.9;
    }
    if (hour >= 7 && hour <= 9) return 1.55;
    if (hour >= 17 && hour <= 19) return 1.7;
    if (hour >= 10 && hour <= 16) return 1.15;
    if (hour >= 20 && hour <= 22) return 1.05;
    return 0.9;
  }

  /// Scale the supplied sample base duration, rounded to the nearest minute.
  @override
  int duration(int baseMinutes, int weekday, int hour) {
    _validateBase(baseMinutes);
    return (baseMinutes * factor(weekday, hour)).round();
  }

  @override
  List<int> hourlyDurations(int baseMinutes, int weekday) {
    _validateBase(baseMinutes);
    _validateWeekday(weekday);
    return List<int>.unmodifiable(
      List<int>.generate(24, (hour) => duration(baseMinutes, weekday, hour)),
    );
  }

  void _validateBase(int baseMinutes) {
    if (baseMinutes < 0) throw RangeError.value(baseMinutes, 'baseMinutes');
  }

  void _validateWeekday(int weekday) {
    if (weekday < 1 || weekday > 7) {
      throw RangeError.range(weekday, 1, 7, 'weekday');
    }
  }
}
