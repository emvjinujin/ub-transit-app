import 'package:flutter_test/flutter_test.dart';
import 'package:ub_transit_app/discovery_data.dart';
import 'package:ub_transit_app/transit_data.dart';
import 'package:ub_transit_app/travel_data.dart';

void main() {
  test('IDs are unique and lookup returns the original place', () {
    expect(
      discoveryPlaces,
      hasLength(demoStops.length + travelPlaces.length - 1),
    );
    expect(
      discoveryPlaces.map((place) => place.id).toSet(),
      hasLength(discoveryPlaces.length),
    );
    for (final place in discoveryPlaces) {
      expect(discoveryPlaceById(place.id), same(place));
      expect(place.name(false), isNotEmpty);
      expect(place.name(true), isNotEmpty);
      expect(place.description(false), isNotEmpty);
      expect(place.description(true), isNotEmpty);
    }
    expect(discoveryPlaceById('missing'), isNull);
    expect(discoveryPlaceById(''), isNull);
  });

  test('city places reuse every existing sample stop and its coordinates', () {
    final cityPlaces = discoveryPlaces.where((place) => place.stopId != null);
    expect(cityPlaces, hasLength(demoStops.length));
    for (final stop in demoStops) {
      final place = discoveryPlaceById(stop.id)!;
      expect(place.nameMn, stop.name);
      expect(place.stopId, stop.id);
      expect(place.travelPlaceId, isNull);
      expect(place.lat, stop.lat);
      expect(place.lon, stop.lon);
    }
  });

  test(
    'intercity entries refer to existing destinations without invented markers',
    () {
      final intercity = discoveryPlaces.where(
        (place) => place.category == DiscoveryCategory.intercity,
      );
      expect(intercity, hasLength(travelPlaces.length - 1));
      expect(discoveryPlaceById('travel_ub'), isNull);
      for (final destination in travelPlaces.where(
        (place) => place.id != 'ub',
      )) {
        final place = discoveryPlaceById('travel_${destination.id}')!;
        expect(place.travelPlaceId, destination.id);
        expect(place.stopId, isNull);
        expect(place.nameMn, destination.mn);
        expect(place.nameEn, destination.en);
        expect(place.lat, isNull);
        expect(place.lon, isNull);
        expect(place.visitorPick, isFalse);
      }
    },
  );

  test('categories and visitor picks follow the existing landmark groups', () {
    for (final id in ['sukhbaatar', 'zaisan', 'muis']) {
      expect(discoveryPlaceById(id)!.category, DiscoveryCategory.sights);
    }
    for (final id in ['ikh_delguur', 'narantuul']) {
      expect(discoveryPlaceById(id)!.category, DiscoveryCategory.shopping);
    }
    for (final id in ['dragon', 'sapporo', 'baruun']) {
      expect(discoveryPlaceById(id)!.category, DiscoveryCategory.stops);
    }
    expect(
      discoveryPlaces
          .where((place) => place.visitorPick)
          .map((place) => place.id)
          .toSet(),
      {'sukhbaatar', 'zaisan', 'ikh_delguur', 'narantuul'},
    );
    for (final category in DiscoveryCategory.values) {
      expect(discoveryCategoryName(category, false), isNotEmpty);
      expect(discoveryCategoryName(category, true), isNotEmpty);
    }
  });

  test(
    'search supports Cyrillic case, whitespace and simple vowel variants',
    () {
      expect(
        discoveryPlaceById('sukhbaatar')!.matches('  СҮХБААТАРЫН   ТАЛБАЙ '),
        isTrue,
      );
      expect(discoveryPlaceById('sukhbaatar')!.matches('сухбаатар'), isTrue);
      expect(
        discoveryPlaceById('ikh_delguur')!.matches('улсын их дэлгуур'),
        isTrue,
      );
      expect(discoveryPlaceById('travel_murun')!.matches('МОРОН'), isTrue);
    },
  );

  test('common Latin aliases and separators match the intended place', () {
    final aliases = <String, List<String>>{
      'dragon': ['DRAKON', 'dragon'],
      'sapporo': ['SAPORO'],
      'baruun': ['BARUUN-4_ZAM', 'baruun4zam', 'baruun dorvon zam'],
      'ikh_delguur': ['ULSYN IH DELGUUR', 'UID', 'state department store'],
      'sukhbaatar': ['SUHBAATAR talbai', 'sukhbaatar square'],
      'muis': ['NUM', 'MUIS', 'national university of mongolia'],
      'narantuul': ['NARAN-TUUL ZAH'],
      'zaisan': ['ZAYSAN'],
      'travel_darkhan': ['DARHAN'],
      'travel_kharkhorin': ['HAR-HORIN'],
      'travel_dalanzadgad': ['DALAN_ZADGAD'],
      'travel_murun': ['MÖRÖN', 'MURUN'],
      'travel_olgii': ['BAYAN-ÜLGII', 'ölgii'],
    };
    for (final entry in aliases.entries) {
      for (final query in entry.value) {
        expect(
          discoveryPlaceById(entry.key)!.matches(query),
          isTrue,
          reason: '${entry.key}: $query',
        );
      }
    }
  });

  test(
    'every query word must match and unrelated queries produce no results',
    () {
      final square = discoveryPlaceById('sukhbaatar')!;
      expect(square.matches('suhbaatar square'), isTrue);
      expect(square.matches('suhbaatar zaisan'), isFalse);
      expect(
        discoveryPlaces.where((place) => place.matches('no-such-place-xyz')),
        isEmpty,
      );
      expect(discoveryPlaces.every((place) => place.matches('')), isTrue);
      expect(
        discoveryPlaces.every((place) => place.matches('  \n\t ')),
        isTrue,
      );
      expect(discoveryPlaces.where((place) => place.matches('😀')), isEmpty);
      expect(discoveryPlaces.where((place) => place.matches('---')), isEmpty);
    },
  );

  test('place list and alias values are defensive immutable collections', () {
    expect(() => discoveryPlaces.clear(), throwsUnsupportedError);
    expect(
      () => discoveryPlaces.first.aliases.add('new'),
      throwsUnsupportedError,
    );
    final input = ['sample alias'];
    final place = DiscoveryPlace(
      id: 'fixture',
      nameMn: 'Жишээ',
      nameEn: 'Fixture',
      descriptionMn: 'Жишээ тайлбар',
      descriptionEn: 'Fixture description',
      category: DiscoveryCategory.stops,
      aliases: input,
    );
    input.clear();
    expect(place.aliases, ['sample alias']);
    expect(() => place.aliases.clear(), throwsUnsupportedError);
  });
}
