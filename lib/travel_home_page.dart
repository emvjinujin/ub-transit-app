import 'package:flutter/material.dart';

import 'travel_data.dart';
import 'travel_motion.dart';
import 'travel_search.dart';
import 'travel_search_sheet.dart';
import 'travel_store.dart';
import 'travel_ui.dart';

typedef TravelSearchAction = void Function(String originId, String? destinationId, TravelMode? mode, DateTime date);

class TravelHomePage extends StatefulWidget {
  const TravelHomePage({super.key, required this.store, required this.onMenu, required this.onSearch});
  final TravelStore store;
  final VoidCallback onMenu;
  final TravelSearchAction onSearch;
  @override
  State<TravelHomePage> createState() => _TravelHomePageState();
}

class _Destination {
  const _Destination(this.place, this.fastest, this.cheapest, this.modes);
  final TravelPlace place;
  final TravelJourney fastest;
  final TravelJourney cheapest;
  final Set<TravelMode> modes;
}

class _TravelHomePageState extends State<TravelHomePage> {
  final String _originId = 'ub';
  DateTime _date = DateUtilsWithoutMaterial.today();
  TravelMode? _mode;
  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);

  Future<void> _openSearch() async {
    final result = await showTravelSearchSheet(context, english: _english, originId: _originId, destinationId: null, date: _date);
    if (!mounted || result == null) return;
    setState(() => _date = result.date);
    widget.onSearch(result.origin, result.destination, _mode, result.date);
  }

  List<_Destination> _destinations() {
    final list = <_Destination>[];
    for (final place in travelPlaces.where((p) => p.id != _originId)) {
      final journeys = travelJourneys.where((j) => j.originId == _originId && j.destinationId == place.id).toList();
      final filtered = _mode == null ? journeys : journeys.where((j) => j.mode == _mode).toList();
      if (filtered.isEmpty) continue;
      filtered.sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));
      final fastest = filtered.first;
      final cheapest = filtered.reduce((a, b) => a.price <= b.price ? a : b);
      list.add(_Destination(place, fastest, cheapest, {for (final j in journeys) j.mode}));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.store, builder: (context, _) {
    final destinations = _destinations();
    return ColoredBox(color: Colors.white, child: SafeArea(bottom: false, child: Column(children: [
      // Search header
      Container(
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 4))]),
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 4), child: Row(children: [
            Expanded(child: Semantics(button: true, label: _t('Аялал хайх', 'Search journeys'), child: InkWell(
              onTap: _openSearch, borderRadius: BorderRadius.circular(40),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40), border: Border.all(color: const Color(0xFFEBEBEB)), boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 3))]),
                child: Row(children: [
                  const Icon(Icons.search_rounded, size: 24, color: travelInk),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_t('Хаашаа аялах вэ?', 'Where to?'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${_t('Улаанбаатараас', 'From Ulaanbaatar')} · ${travelShortDate(_date, _english)} · ${_mode == null ? _t('Бүх тээвэр', 'Any transport') : travelModeName(_mode!, _english)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: travelMuted)),
                  ])),
                ]),
              ),
            ))),
            const SizedBox(width: 10),
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: travelBorder)),
              child: IconButton(onPressed: widget.onMenu, tooltip: _t('Цэс', 'Menu'), icon: const Icon(Icons.menu_rounded, size: 20, color: travelInk)),
            ),
          ])),
          TravelModeTabs(english: _english, selected: _mode, onChanged: (mode) => setState(() => _mode = mode)),
        ]),
      ),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(22, 22, 22, 28), children: [
        Text(_t('Улаанбаатараас хаашаа ч', 'Anywhere from Ulaanbaatar'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.4)),
        const SizedBox(height: 4),
        Text(_t('Очих газраа сонгоод тээврийн хувилбаруудыг харьцуул.', 'Pick a place and compare the ways to get there.'), style: const TextStyle(fontSize: 13, color: travelMuted)),
        const SizedBox(height: 20),
        if (destinations.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Column(children: [
          const Icon(Icons.travel_explore_rounded, size: 44, color: travelMuted), const SizedBox(height: 14),
          Text(_t('Энэ тээврээр жишээ аялал алга', 'No sample trips for this transport'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ])),
        for (var i = 0; i < destinations.length; i++) FadeInUp(key: ValueKey('dest-${destinations[i].place.id}-${_mode?.name}'), index: i, child: Padding(padding: const EdgeInsets.only(bottom: 30), child: _DestinationCard(
          destination: destinations[i], english: _english, favourite: i < 2 && _mode == null,
          onTap: () => widget.onSearch(_originId, destinations[i].place.id, _mode, _date),
        ))),
        TravelSampleNotice(english: _english),
      ])),
    ])));
  });
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination, required this.english, required this.favourite, required this.onTap});
  final _Destination destination;
  final bool english;
  final bool favourite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final place = destination.place;
    final fastest = destination.fastest;
    final cheapest = destination.cheapest;
    return Semantics(button: true, label: place.name(english), child: Pressable(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(aspectRatio: 1.08, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Stack(children: [
          Positioned.fill(child: SteppeLandscape(variant: travelPlaceVariant(place.id))),
          if (favourite) Positioned(left: 14, top: 14, child: TravelBadge(label: travelText(english, 'Аялагчдын сонголт', 'Traveller favourite'))),
          Positioned(right: 14, top: 14, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(30)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final mode in TravelMode.values.where(destination.modes.contains)) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Icon(travelModeIcon(mode), size: 15, color: Colors.white)),
            ]),
          )),
        ]))),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(place.name(english), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.schedule_rounded, size: 15, color: travelInk), const SizedBox(width: 4),
            Text(fastest.durationLabel(english), style: const TextStyle(fontSize: 14)),
          ]),
        ]),
        const SizedBox(height: 3),
        Text(travelPlaceTagline(place.id, english), style: const TextStyle(fontSize: 14, color: travelMuted)),
        const SizedBox(height: 2),
        Text('${travelModeName(fastest.mode, english)} · ${fastest.departureLabel} ${travelText(english, 'хөдөлнө', 'departure')}', style: const TextStyle(fontSize: 14, color: travelMuted)),
        const SizedBox(height: 6),
        TravelPriceText(
          price: cheapest.price,
          prefix: english ? 'from' : null,
          unit: cheapest.mode == TravelMode.car ? travelText(english, '-с / машин', '/ vehicle') : travelText(english, '-с / хүн', '/ person'),
        ),
      ]),
    ));
  }
}
