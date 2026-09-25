/// Offline demonstration data. Stop names refer to Ulaanbaatar landmarks,
/// but coordinates are approximate and route connections/times are fictional.
/// These routes must not be used as real public transport directions.
library;

class TransitStop {
  const TransitStop({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
  });

  final String id;
  final String name;
  final double lat;
  final double lon;
}

class TransitRoute {
  TransitRoute({
    required this.id,
    required this.code,
    required this.name,
    required List<String> stopIds,
    required this.minutesPerHop,
  }) : stopIds = List.unmodifiable(stopIds);

  const TransitRoute._({
    required this.id,
    required this.code,
    required this.name,
    required this.stopIds,
    required this.minutesPerHop,
  });

  final String id;
  final String code;
  final String name;
  final List<String> stopIds;
  final int minutesPerHop;
}

class RouteLeg {
  RouteLeg({
    required this.route,
    required this.from,
    required this.to,
    required List<String> stopIds,
    required this.minutes,
  }) : stopIds = List.unmodifiable(stopIds);

  final TransitRoute route;
  final TransitStop from;
  final TransitStop to;
  final List<String> stopIds;
  final int minutes;
}

class JourneyPlan {
  JourneyPlan({required List<RouteLeg> legs, required this.totalMinutes})
    : legs = List.unmodifiable(legs);

  final List<RouteLeg> legs;

  /// Includes [demoTransferMinutes] for a journey with a transfer.
  final int totalMinutes;
}

const demoTransferMinutes = 5;

const demoStops = <TransitStop>[
  TransitStop(id: 'dragon', name: 'Драгон', lat: 47.9106, lon: 106.8273),
  TransitStop(id: 'sapporo', name: 'Саппоро', lat: 47.9145, lon: 106.8580),
  TransitStop(id: 'baruun', name: 'Баруун 4 зам', lat: 47.9163, lon: 106.8929),
  TransitStop(
    id: 'ikh_delguur',
    name: 'Улсын их дэлгүүр',
    lat: 47.9165,
    lon: 106.9068,
  ),
  TransitStop(
    id: 'sukhbaatar',
    name: 'Сүхбаатарын талбай',
    lat: 47.9188,
    lon: 106.9176,
  ),
  TransitStop(id: 'muis', name: 'МУИС', lat: 47.9230, lon: 106.9210),
  TransitStop(id: 'narantuul', name: 'Нарантуул', lat: 47.9055, lon: 106.9472),
  TransitStop(id: 'zaisan', name: 'Зайсан', lat: 47.8849, lon: 106.9155),
];

/// Д means demo. These are invented routes, not official bus route numbers.
const demoRoutes = <TransitRoute>[
  TransitRoute._(
    id: 'demo_1',
    code: 'Д:1',
    name: 'Драгон → Сүхбаатарын талбай',
    stopIds: ['dragon', 'sapporo', 'baruun', 'ikh_delguur', 'sukhbaatar'],
    minutesPerHop: 4,
  ),
  TransitRoute._(
    id: 'demo_2',
    code: 'Д:2',
    name: 'Сүхбаатарын талбай → Зайсан',
    stopIds: ['sukhbaatar', 'muis', 'narantuul', 'zaisan'],
    minutesPerHop: 5,
  ),
  TransitRoute._(
    id: 'demo_3',
    code: 'Д:3',
    name: 'Зайсан → МУИС',
    stopIds: ['zaisan', 'ikh_delguur', 'sukhbaatar', 'muis'],
    minutesPerHop: 6,
  ),
  TransitRoute._(
    id: 'demo_4',
    code: 'Д:4',
    name: 'Нарантуул → Драгон',
    stopIds: [
      'narantuul',
      'muis',
      'sukhbaatar',
      'ikh_delguur',
      'baruun',
      'sapporo',
      'dragon',
    ],
    minutesPerHop: 5,
  ),
];

TransitStop? stopById(String id) {
  for (final stop in demoStops) {
    if (stop.id == id) return stop;
  }
  return null;
}

/// Matches a route code/name or any stop it serves. Empty text shows all routes.
List<TransitRoute> searchRoutes(String query) {
  final term = query.trim().toLowerCase();
  return List.unmodifiable(
    demoRoutes.where((route) {
      return route.code.toLowerCase().contains(term) ||
          route.name.toLowerCase().contains(term) ||
          route.stopIds.any(
            (id) => stopById(id)!.name.toLowerCase().contains(term),
          );
    }),
  );
}

/// Returns forward-only direct or one-transfer trips, shortest estimate first.
/// A stop sequence is shown once, preferring a direct trip where available.
/// Transfer trips that revisit a stop are rejected to avoid pointless detours.
List<JourneyPlan> planJourneys(String originId, String destinationId) {
  if (originId == destinationId ||
      stopById(originId) == null ||
      stopById(destinationId) == null) {
    return const [];
  }

  final journeys = <String, JourneyPlan>{};
  final directPaths = <String>{};
  for (final route in demoRoutes) {
    final leg = _forwardLeg(route, originId, destinationId);
    if (leg == null) continue;
    final signature = leg.stopIds.join('|');
    directPaths.add(signature);
    _keepBest(
      journeys,
      signature,
      JourneyPlan(legs: [leg], totalMinutes: leg.minutes),
    );
  }

  for (final firstRoute in demoRoutes) {
    final startIndex = firstRoute.stopIds.indexOf(originId);
    if (startIndex < 0) continue;
    for (final transferId in firstRoute.stopIds.skip(startIndex + 1)) {
      if (transferId == destinationId) continue;
      final firstLeg = _forwardLeg(firstRoute, originId, transferId)!;
      for (final secondRoute in demoRoutes) {
        if (secondRoute.id == firstRoute.id) continue;
        final secondLeg = _forwardLeg(secondRoute, transferId, destinationId);
        if (secondLeg == null) continue;
        final path = [...firstLeg.stopIds, ...secondLeg.stopIds.skip(1)];
        if (path.toSet().length != path.length) continue;
        final signature = path.join('|');
        if (directPaths.contains(signature)) continue;
        _keepBest(
          journeys,
          signature,
          JourneyPlan(
            legs: [firstLeg, secondLeg],
            totalMinutes:
                firstLeg.minutes + secondLeg.minutes + demoTransferMinutes,
          ),
        );
      }
    }
  }
  final result = journeys.values.toList()..sort(_comparePlans);
  return List.unmodifiable(result);
}

RouteLeg? _forwardLeg(TransitRoute route, String fromId, String toId) {
  final start = route.stopIds.indexOf(fromId);
  final end = route.stopIds.indexOf(toId);
  if (start < 0 || end <= start) return null;
  return RouteLeg(
    route: route,
    from: stopById(fromId)!,
    to: stopById(toId)!,
    stopIds: route.stopIds.sublist(start, end + 1),
    minutes: (end - start) * route.minutesPerHop,
  );
}

void _keepBest(
  Map<String, JourneyPlan> journeys,
  String signature,
  JourneyPlan plan,
) {
  final previous = journeys[signature];
  if (previous == null || _comparePlans(plan, previous) < 0) {
    journeys[signature] = plan;
  }
}

int _comparePlans(JourneyPlan a, JourneyPlan b) {
  final timeOrder = a.totalMinutes.compareTo(b.totalMinutes);
  if (timeOrder != 0) return timeOrder;
  final transferOrder = a.legs.length.compareTo(b.legs.length);
  if (transferOrder != 0) return transferOrder;
  String stableKey(JourneyPlan plan) => plan.legs
      .map((leg) => '${leg.route.id}:${leg.from.id}:${leg.to.id}')
      .join('|');
  return stableKey(a).compareTo(stableKey(b));
}
