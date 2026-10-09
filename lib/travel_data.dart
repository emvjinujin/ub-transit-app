/// Fictional journeys for the tourism prototype. Departure times, journey
/// durations, fares and operator names are examples, not published services.
library;

enum TravelMode { bus, train, flight, car }

enum TravelSort { fastest, cheapest, departure }

class TravelPlace {
  const TravelPlace({required this.id, required this.mn, required this.en});

  final String id;
  final String mn;
  final String en;

  String name(bool english) => english ? en : mn;
}

class TravelJourney {
  const TravelJourney({
    required this.id,
    required this.originId,
    required this.destinationId,
    required this.mode,
    required this.departureMinutes,
    required this.durationMinutes,
    required this.price,
    required this.operatorMn,
    required this.operatorEn,
    required this.noteMn,
    required this.noteEn,
  });

  final String id;
  final String originId;
  final String destinationId;
  final TravelMode mode;

  /// Minutes after midnight on the selected departure day.
  final int departureMinutes;
  final int durationMinutes;

  /// Sample MNT fare per traveller. Car examples are per-vehicle estimates;
  /// their notes explain this distinction. No payment or booking is offered.
  final int price;
  final String operatorMn;
  final String operatorEn;
  final String noteMn;
  final String noteEn;

  TravelPlace get origin => travelPlaceById(originId);
  TravelPlace get destination => travelPlaceById(destinationId);
  String get departureLabel => _clockLabel(departureMinutes);
  String get arrivalLabel => _clockLabel(departureMinutes + durationMinutes);
  int get dayOffset => (departureMinutes + durationMinutes) ~/ (24 * 60);
  int get arrivalDayOffset => dayOffset;
  bool get overnight => dayOffset > 0;

  String durationLabel(bool english) {
    final hours = durationMinutes ~/ 60;
    final minutes = durationMinutes % 60;
    if (hours == 0) return english ? '$minutes min' : '$minutes мин';
    if (minutes == 0) return english ? '$hours hr' : '$hours цаг';
    return english ? '$hours hr $minutes min' : '$hours цаг $minutes мин';
  }

  String operatorName(bool english) => english ? operatorEn : operatorMn;
  String note(bool english) => english ? noteEn : noteMn;
}

String _clockLabel(int minutes) {
  final withinDay = minutes % (24 * 60);
  final hour = (withinDay ~/ 60).toString().padLeft(2, '0');
  final minute = (withinDay % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

const travelPlaces = <TravelPlace>[
  TravelPlace(id: 'ub', mn: 'Улаанбаатар', en: 'Ulaanbaatar'),
  TravelPlace(id: 'darkhan', mn: 'Дархан', en: 'Darkhan'),
  TravelPlace(id: 'erdenet', mn: 'Эрдэнэт', en: 'Erdenet'),
  TravelPlace(id: 'kharkhorin', mn: 'Хархорин', en: 'Kharkhorin'),
  TravelPlace(id: 'dalanzadgad', mn: 'Даланзадгад', en: 'Dalanzadgad'),
  TravelPlace(id: 'murun', mn: 'Мөрөн', en: 'Murun'),
  TravelPlace(id: 'olgii', mn: 'Өлгий', en: 'Olgii'),
];

TravelPlace travelPlaceById(String id) =>
    travelPlaces.firstWhere((place) => place.id == id);

TravelJourney? travelJourneyById(String id) {
  for (final journey in travelJourneys) {
    if (journey.id == id) return journey;
  }
  return null;
}

const _busNoteMn = 'Нэг хүний жишээ үнэ. Буудал, хуваарь баталгаажаагүй.';
const _busNoteEn = 'Sample fare per traveller. Stations and schedules are unverified.';
const _trainNoteMn = 'Нэг хүний жишээ үнэ. Вагон, суудал болон хуваарь баталгаажаагүй.';
const _trainNoteEn = 'Sample fare per traveller. Coach, seats and schedule are unverified.';
const _flightNoteMn = 'Нэг хүний жишээ үнэ. Нисэх буудлын шилжилт, бүртгэлийн хугацаа ороогүй.';
const _flightNoteEn = 'Sample fare per traveller. Airport transfers and check-in time are excluded.';
const _carNoteMn = 'Нэг машины жишээ зардал. Өөрийн аяллын төлөвлөгөө; захиалгат үйлчилгээ биш. Зам, цаг агаараас хугацаа өөрчлөгдөнө.';
const _carNoteEn = 'Sample cost per vehicle for your own itinerary, not a bookable service. Roads and weather affect travel time.';

const travelJourneys = <TravelJourney>[
  TravelJourney(
    id: 'ub_darkhan_bus',
    originId: 'ub',
    destinationId: 'darkhan',
    mode: TravelMode.bus,
    departureMinutes: 8 * 60,
    durationMinutes: 240,
    price: 25000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_darkhan_train',
    originId: 'ub',
    destinationId: 'darkhan',
    mode: TravelMode.train,
    departureMinutes: 20 * 60 + 30,
    durationMinutes: 360,
    price: 18000,
    operatorMn: 'Галт тэрэг · жишээ',
    operatorEn: 'Sample train',
    noteMn: _trainNoteMn,
    noteEn: _trainNoteEn,
  ),
  TravelJourney(
    id: 'ub_darkhan_car',
    originId: 'ub',
    destinationId: 'darkhan',
    mode: TravelMode.car,
    departureMinutes: 9 * 60,
    durationMinutes: 210,
    price: 85000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
  TravelJourney(
    id: 'ub_erdenet_bus',
    originId: 'ub',
    destinationId: 'erdenet',
    mode: TravelMode.bus,
    departureMinutes: 9 * 60,
    durationMinutes: 390,
    price: 35000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_erdenet_train',
    originId: 'ub',
    destinationId: 'erdenet',
    mode: TravelMode.train,
    departureMinutes: 18 * 60 + 40,
    durationMinutes: 660,
    price: 28000,
    operatorMn: 'Галт тэрэг · жишээ',
    operatorEn: 'Sample train',
    noteMn: _trainNoteMn,
    noteEn: _trainNoteEn,
  ),
  TravelJourney(
    id: 'ub_erdenet_car',
    originId: 'ub',
    destinationId: 'erdenet',
    mode: TravelMode.car,
    departureMinutes: 9 * 60 + 30,
    durationMinutes: 330,
    price: 130000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
  TravelJourney(
    id: 'ub_kharkhorin_bus',
    originId: 'ub',
    destinationId: 'kharkhorin',
    mode: TravelMode.bus,
    departureMinutes: 8 * 60 + 30,
    durationMinutes: 420,
    price: 40000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_kharkhorin_car',
    originId: 'ub',
    destinationId: 'kharkhorin',
    mode: TravelMode.car,
    departureMinutes: 9 * 60,
    durationMinutes: 360,
    price: 150000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
  TravelJourney(
    id: 'ub_dalanzadgad_bus',
    originId: 'ub',
    destinationId: 'dalanzadgad',
    mode: TravelMode.bus,
    departureMinutes: 8 * 60,
    durationMinutes: 600,
    price: 55000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_dalanzadgad_flight',
    originId: 'ub',
    destinationId: 'dalanzadgad',
    mode: TravelMode.flight,
    departureMinutes: 11 * 60 + 20,
    durationMinutes: 85,
    price: 240000,
    operatorMn: 'Нислэг · жишээ',
    operatorEn: 'Sample flight',
    noteMn: _flightNoteMn,
    noteEn: _flightNoteEn,
  ),
  TravelJourney(
    id: 'ub_dalanzadgad_car',
    originId: 'ub',
    destinationId: 'dalanzadgad',
    mode: TravelMode.car,
    departureMinutes: 7 * 60 + 30,
    durationMinutes: 510,
    price: 220000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
  TravelJourney(
    id: 'ub_murun_bus',
    originId: 'ub',
    destinationId: 'murun',
    mode: TravelMode.bus,
    departureMinutes: 18 * 60,
    durationMinutes: 840,
    price: 65000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_murun_flight',
    originId: 'ub',
    destinationId: 'murun',
    mode: TravelMode.flight,
    departureMinutes: 10 * 60,
    durationMinutes: 95,
    price: 290000,
    operatorMn: 'Нислэг · жишээ',
    operatorEn: 'Sample flight',
    noteMn: _flightNoteMn,
    noteEn: _flightNoteEn,
  ),
  TravelJourney(
    id: 'ub_murun_car',
    originId: 'ub',
    destinationId: 'murun',
    mode: TravelMode.car,
    departureMinutes: 7 * 60,
    durationMinutes: 720,
    price: 280000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
  TravelJourney(
    id: 'ub_olgii_bus',
    originId: 'ub',
    destinationId: 'olgii',
    mode: TravelMode.bus,
    departureMinutes: 15 * 60,
    durationMinutes: 1920,
    price: 125000,
    operatorMn: 'Автобус · жишээ',
    operatorEn: 'Sample bus',
    noteMn: _busNoteMn,
    noteEn: _busNoteEn,
  ),
  TravelJourney(
    id: 'ub_olgii_flight',
    originId: 'ub',
    destinationId: 'olgii',
    mode: TravelMode.flight,
    departureMinutes: 12 * 60 + 15,
    durationMinutes: 150,
    price: 430000,
    operatorMn: 'Нислэг · жишээ',
    operatorEn: 'Sample flight',
    noteMn: _flightNoteMn,
    noteEn: _flightNoteEn,
  ),
  TravelJourney(
    id: 'ub_olgii_car',
    originId: 'ub',
    destinationId: 'olgii',
    mode: TravelMode.car,
    departureMinutes: 7 * 60,
    durationMinutes: 1800,
    price: 620000,
    operatorMn: 'Өөрийн машинаар',
    operatorEn: 'Self-drive itinerary',
    noteMn: _carNoteMn,
    noteEn: _carNoteEn,
  ),
];

List<TravelJourney> filterTravelJourneys({
  String? originId,
  String? destinationId,
  TravelMode? mode,
  TravelSort sort = TravelSort.fastest,
  String query = '',
}) {
  final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
  final journeys = travelJourneys.where((journey) {
    if (originId != null && journey.originId != originId) return false;
    if (destinationId != null && journey.destinationId != destinationId) {
      return false;
    }
    if (mode != null && journey.mode != mode) return false;
    final searchable = '${journey.origin.mn} ${journey.origin.en} '
        '${journey.destination.mn} ${journey.destination.en} '
        '${journey.operatorMn} ${journey.operatorEn}'.toLowerCase();
    return words.every(searchable.contains);
  }).toList();
  journeys.sort((a, b) {
    final primary = switch (sort) {
      TravelSort.fastest => a.durationMinutes.compareTo(b.durationMinutes),
      TravelSort.cheapest => a.price.compareTo(b.price),
      TravelSort.departure => a.departureMinutes.compareTo(b.departureMinutes),
    };
    if (primary != 0) return primary;
    final departure = a.departureMinutes.compareTo(b.departureMinutes);
    return departure != 0 ? departure : a.id.compareTo(b.id);
  });
  return journeys;
}
