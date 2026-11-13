import 'transit_data.dart';
import 'travel_data.dart';

enum DiscoveryCategory { all, sights, shopping, stops, intercity }

/// A discoverable place in the offline prototype. City coordinates are reused
/// from [demoStops] and remain approximate; intercity entries have no marker.
class DiscoveryPlace {
  DiscoveryPlace({
    required this.id,
    required this.nameMn,
    required this.nameEn,
    required this.descriptionMn,
    required this.descriptionEn,
    required this.category,
    this.stopId,
    this.travelPlaceId,
    this.lat,
    this.lon,
    this.visitorPick = false,
    List<String> aliases = const [],
  }) : aliases = List<String>.unmodifiable(aliases),
       assert((lat == null) == (lon == null));

  final String id;
  final String nameMn;
  final String nameEn;
  final String descriptionMn;
  final String descriptionEn;
  final DiscoveryCategory category;
  final String? stopId;
  final String? travelPlaceId;
  final double? lat;
  final double? lon;
  final bool visitorPick;
  final List<String> aliases;

  String name(bool english) => english ? nameEn : nameMn;
  String description(bool english) => english ? descriptionEn : descriptionMn;

  /// Matches every word across names and common Cyrillic/Latin spellings.
  /// Punctuation, word separators and simple vowel variants are normalized.
  bool matches(String query) {
    final normalized = _normalizeDiscoveryText(query);
    if (normalized.isEmpty) return query.trim().isEmpty;
    final candidates = [
      id,
      nameMn,
      nameEn,
      ...aliases,
    ].map(_normalizeDiscoveryText).toList(growable: false);
    return normalized
        .split(' ')
        .every(
          (word) => candidates.any(
            (candidate) =>
                candidate.contains(word) ||
                candidate.replaceAll(' ', '').contains(word),
          ),
        );
  }
}

String _normalizeDiscoveryText(String value) => value
    .toLowerCase()
    .replaceAll('ё', 'е')
    .replaceAll('ө', 'о')
    .replaceAll('ү', 'у')
    .replaceAll('ö', 'o')
    .replaceAll('ü', 'u')
    .replaceAll(RegExp(r'[^a-z0-9а-я]+', unicode: true), ' ')
    .trim();

String discoveryCategoryName(DiscoveryCategory category, bool english) =>
    switch (category) {
      DiscoveryCategory.all => english ? 'All' : 'Бүгд',
      DiscoveryCategory.sights => english ? 'Sights' : 'Үзэх газар',
      DiscoveryCategory.shopping => english ? 'Shopping' : 'Худалдаа',
      DiscoveryCategory.stops => english ? 'Stops' : 'Буудал',
      DiscoveryCategory.intercity => english ? 'Intercity' : 'Хот хооронд',
    };

class _CityPlaceCopy {
  const _CityPlaceCopy({
    required this.nameEn,
    required this.category,
    required this.descriptionMn,
    required this.descriptionEn,
    this.visitorPick = false,
    this.aliases = const [],
  });

  final String nameEn;
  final DiscoveryCategory category;
  final String descriptionMn;
  final String descriptionEn;
  final bool visitorPick;
  final List<String> aliases;
}

const _cityPlaceCopy = <String, _CityPlaceCopy>{
  'dragon': _CityPlaceCopy(
    nameEn: 'Dragon',
    category: DiscoveryCategory.stops,
    descriptionMn:
        'Драгон орчмын жишээ буудал. Хотын демо замаа эндээс төлөвлөөрэй.',
    descriptionEn:
        'A sample stop in the Dragon area. Plan a city demo journey from here.',
    aliases: ['dragon', 'drakon', 'драгон'],
  ),
  'sapporo': _CityPlaceCopy(
    nameEn: 'Sapporo',
    category: DiscoveryCategory.stops,
    descriptionMn:
        'Саппоро орчмын жишээ буудал. Тэмдэглэгээний байрлал ойролцоо.',
    descriptionEn:
        'A sample stop in the Sapporo area. The marker location is approximate.',
    aliases: ['sapporo', 'saporo', 'саппоро', 'сапоро'],
  ),
  'baruun': _CityPlaceCopy(
    nameEn: 'Baruun 4 Zam',
    category: DiscoveryCategory.stops,
    descriptionMn:
        'Баруун 4 зам орчмын жишээ буудал. Хотын демо чиглэлүүдийг харна.',
    descriptionEn:
        'A sample stop around Baruun 4 Zam. Explore the city demo routes.',
    aliases: [
      'baruun 4 zam',
      'baruun4zam',
      'baruun dorvon zam',
      'baruun durvun zam',
      'баруун дөрвөн зам',
      '4 zam',
    ],
  ),
  'ikh_delguur': _CityPlaceCopy(
    nameEn: 'State Department Store',
    category: DiscoveryCategory.shopping,
    visitorPick: true,
    descriptionMn:
        'Улсын их дэлгүүр орчмын танил цэг. Нээх цаг, үйлчилгээний мэдээлэл холбогдоогүй.',
    descriptionEn:
        'A landmark around the State Department Store. Opening hours and services are not connected.',
    aliases: [
      'ikh delguur',
      'ih delguur',
      'ulsyn ikh delguur',
      'ulsin ih delguur',
      'uid',
      'uide',
      'их дэлгүүр',
    ],
  ),
  'sukhbaatar': _CityPlaceCopy(
    nameEn: 'Sukhbaatar Square',
    category: DiscoveryCategory.sights,
    visitorPick: true,
    descriptionMn:
        'Хотын төвийн танил цэг. Газрын зураг дээрх тэмдэглэгээ ойролцоо.',
    descriptionEn:
        'A familiar city-centre landmark. The map marker is approximate.',
    aliases: [
      'sukhbaatar',
      'suhbaatar',
      'sukhbaataryn talbai',
      'sukhbaatariin talbai',
      'suhbaatariin talbai',
      'suhiin talbai',
      'сүхбаатар',
      'талбай',
    ],
  ),
  'muis': _CityPlaceCopy(
    nameEn: 'National University of Mongolia',
    category: DiscoveryCategory.sights,
    descriptionMn:
        'МУИС орчмын жишээ цэг. Хотын демо замын хувилбаруудтай танилцаарай.',
    descriptionEn:
        'A sample place around NUM. Explore the city demo journey options.',
    aliases: [
      'muis',
      'num',
      'ih surguuli',
      'ikh surguuli',
      'муис',
      'их сургууль',
    ],
  ),
  'narantuul': _CityPlaceCopy(
    nameEn: 'Narantuul Market',
    category: DiscoveryCategory.shopping,
    visitorPick: true,
    descriptionMn:
        'Нарантуул орчмын худалдааны танил цэг. Газрын зургийн байрлал ойролцоо.',
    descriptionEn:
        'A shopping landmark around Narantuul. The map location is approximate.',
    aliases: [
      'narantuul',
      'naran tuul',
      'naran tul',
      'naran tuul zah',
      'наран туул',
      'зах',
    ],
  ),
  'zaisan': _CityPlaceCopy(
    nameEn: 'Zaisan',
    category: DiscoveryCategory.sights,
    visitorPick: true,
    descriptionMn:
        'Зайсан орчмыг хараад жишээ буудалтай хотын замаа төлөвлөөрэй.',
    descriptionEn:
        'Explore the Zaisan area and plan a city journey with a sample stop.',
    aliases: ['zaisan', 'zaysan', 'zaissan', 'зайсан'],
  ),
};

const _intercityAliases = <String, List<String>>{
  'darkhan': ['darkhan', 'darhan', 'дархан'],
  'erdenet': ['erdenet', 'эрдэнэт'],
  'kharkhorin': [
    'kharkhorin',
    'kharhorin',
    'harhorin',
    'khar khorin',
    'хар хорин',
  ],
  'dalanzadgad': [
    'dalanzadgad',
    'dalandzadgad',
    'dalan zadgad',
    'далан задгад',
  ],
  'murun': ['murun', 'moron', 'mörön', 'muron', 'muren', 'морон'],
  'olgii': [
    'olgii',
    'ölgii',
    'ulgi',
    'ulgyi',
    'bayan olgii',
    'bayan ulgii',
    'баян өлгий',
  ],
};

final List<DiscoveryPlace> discoveryPlaces = List<DiscoveryPlace>.unmodifiable([
  for (final stop in demoStops)
    DiscoveryPlace(
      id: stop.id,
      nameMn: stop.name,
      nameEn: _cityPlaceCopy[stop.id]!.nameEn,
      descriptionMn: _cityPlaceCopy[stop.id]!.descriptionMn,
      descriptionEn: _cityPlaceCopy[stop.id]!.descriptionEn,
      category: _cityPlaceCopy[stop.id]!.category,
      stopId: stop.id,
      lat: stop.lat,
      lon: stop.lon,
      visitorPick: _cityPlaceCopy[stop.id]!.visitorPick,
      aliases: _cityPlaceCopy[stop.id]!.aliases,
    ),
  for (final place in travelPlaces.where((place) => place.id != 'ub'))
    DiscoveryPlace(
      id: 'travel_${place.id}',
      nameMn: place.mn,
      nameEn: place.en,
      descriptionMn:
          'Улаанбаатараас ${place.mn} рүү явах жишээ хувилбаруудыг харьцуулна. Газрын зургийн цэг нэмээгүй.',
      descriptionEn:
          'Compare sample journeys from Ulaanbaatar to ${place.en}. No map marker is provided.',
      category: DiscoveryCategory.intercity,
      travelPlaceId: place.id,
      aliases: _intercityAliases[place.id] ?? const [],
    ),
]);

DiscoveryPlace? discoveryPlaceById(String id) {
  for (final place in discoveryPlaces) {
    if (place.id == id) return place;
  }
  return null;
}
