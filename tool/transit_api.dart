import 'dart:convert';
import 'dart:io';

import 'package:ub_transit_app/transit_data.dart';

enum _Endpoint { stops, routes, journeys, profile, wallet }

final _endpoints = {
  for (final endpoint in _Endpoint.values) '/api/${endpoint.name}': endpoint,
};

final _bearerHeader = RegExp(
  r'^Bearer +([A-Za-z0-9._~+/\-]+=*)$',
  caseSensitive: false,
);

const _demoUserId = 'demo-user';

Future<void> handleTransitApi(HttpRequest request, String token) {
  final response = request.response;
  final endpoint = _endpoints[request.uri.path];
  if (endpoint == null) {
    return _json(response, HttpStatus.notFound, {
      'error': 'API route not found',
    });
  }
  if (request.method != 'GET') {
    response.headers.set(HttpHeaders.allowHeader, 'GET');
    return _json(response, HttpStatus.methodNotAllowed, {
      'error': 'Use GET for this route',
    });
  }

  final requiresToken =
      endpoint != _Endpoint.stops && endpoint != _Endpoint.routes;
  if (requiresToken && !_hasValidToken(request, token)) {
    response.headers.set(HttpHeaders.wwwAuthenticateHeader, 'Bearer');
    return _json(response, HttpStatus.unauthorized, {
      'error': 'A valid Bearer token is required',
    });
  }

  switch (endpoint) {
    case _Endpoint.stops:
      return _json(response, HttpStatus.ok, {
        'demo': true,
        'stops': [
          for (final stop in demoStops)
            {
              'id': stop.id,
              'name': stop.name,
              'lat': stop.lat,
              'lon': stop.lon,
            },
        ],
      });
    case _Endpoint.routes:
      return _json(response, HttpStatus.ok, {
        'demo': true,
        'routes': [
          for (final route in demoRoutes)
            {
              'id': route.id,
              'code': route.code,
              'name': route.name,
              'stopIds': route.stopIds,
              'minutesPerHop': route.minutesPerHop,
            },
        ],
      });
    case _Endpoint.journeys:
      return _journeys(request);
    case _Endpoint.profile:
      return _json(response, HttpStatus.ok, {
        'demo': true,
        'id': _demoUserId,
        'name': 'Демо зорчигч',
      });
    case _Endpoint.wallet:
      return _json(response, HttpStatus.ok, {
        'demo': true,
        'userId': _demoUserId,
        'balance': 10000,
        'currency': 'MNT',
      });
  }
}

Future<void> _journeys(HttpRequest request) {
  final Map<String, List<String>> params;
  try {
    params = request.uri.queryParametersAll;
  } catch (error) {
    if (error is! FormatException && error is! ArgumentError) rethrow;
    return _json(request.response, HttpStatus.badRequest, {
      'error': 'Invalid query encoding',
    });
  }
  final from = params['from'];
  final to = params['to'];
  if (from == null || to == null || from.length != 1 || to.length != 1) {
    return _json(request.response, HttpStatus.badRequest, {
      'error': 'Provide exactly one from stop ID and one to stop ID',
    });
  }
  final fromId = from.single;
  final toId = to.single;
  if (fromId == toId || stopById(fromId) == null || stopById(toId) == null) {
    return _json(request.response, HttpStatus.badRequest, {
      'error': 'from and to must be different known stop IDs',
    });
  }

  return _json(request.response, HttpStatus.ok, {
    'demo': true,
    'journeys': [
      for (final journey in planJourneys(fromId, toId))
        {
          'totalMinutes': journey.totalMinutes,
          'legs': [
            for (final leg in journey.legs)
              {
                'routeId': leg.route.id,
                'from': leg.from.id,
                'to': leg.to.id,
                'stopIds': leg.stopIds,
                'minutes': leg.minutes,
              },
          ],
        },
    ],
  });
}

bool _hasValidToken(HttpRequest request, String token) {
  final authorization = request.headers[HttpHeaders.authorizationHeader];
  if (authorization == null || authorization.length != 1) return false;

  final supplied = _bearerHeader.firstMatch(authorization.single)?.group(1);
  if (supplied == null || supplied.length != token.length) return false;

  var difference = 0;
  for (var index = 0; index < token.length; index++) {
    difference |= supplied.codeUnitAt(index) ^ token.codeUnitAt(index);
  }
  return difference == 0;
}

Future<void> _json(
  HttpResponse response,
  int status,
  Map<String, Object> body,
) async {
  response.statusCode = status;
  response.headers.contentType = ContentType.json;
  response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  response.add(utf8.encode(jsonEncode(body)));
  await response.close();
}
