import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_store.dart' show formatTugrik;
import 'flight_ui.dart';
import 'travel_data.dart';
import 'travel_search.dart';
import 'travel_store.dart';
import 'travel_ui.dart';

class TravelJourneysPage extends StatefulWidget {
  const TravelJourneysPage({
    super.key,
    required this.store,
    required this.search,
  });
  final TravelStore store;
  final TravelSearch search;
  @override
  State<TravelJourneysPage> createState() => _TravelJourneysPageState();
}

class _TravelJourneysPageState extends State<TravelJourneysPage> {
  late final TextEditingController _query;
  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.search.query);
    widget.search.addListener(_syncQuery);
  }

  void _syncQuery() {
    if (_query.text != widget.search.query) {
      _query.value = TextEditingValue(
        text: widget.search.query,
        selection: TextSelection.collapsed(offset: widget.search.query.length),
      );
    }
  }

  @override
  void dispose() {
    widget.search.removeListener(_syncQuery);
    _query.dispose();
    super.dispose();
  }

  Future<void> _editSearch() async {
    final result = await showModalBottomSheet<_SearchSelection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) =>
          _SearchSheet(search: widget.search, english: _english),
    );
    if (result != null) {
      widget.search.configure(
        originId: result.origin,
        destinationId: result.destination,
        mode: widget.search.mode,
        date: result.date,
        query: widget.search.query,
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([widget.store, widget.search]),
    builder: (context, _) {
      final results = widget.search.results;
      final origin = travelPlaceById(widget.search.originId);
      final destination = widget.search.destinationId == null
          ? null
          : travelPlaceById(widget.search.destinationId!);
      final flights = widget.search.mode == TravelMode.flight;
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
          children: [
            if (flights)
              FlightSearchHeader(
                english: _english,
                origin: origin,
                destination: destination,
                date: widget.search.date,
                onEdit: _editSearch,
              )
            else ...[
              Text(
                _t('ЗАМ БҮР ӨӨР', 'FIND YOUR WAY'),
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: travelMuted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _t('Аяллаа сонгоё', 'Choose your journey'),
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 30,
                        letterSpacing: -.8,
                        color: travelInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _editSearch,
                    tooltip: _t('Хайлтын нөхцөл', 'Edit search'),
                    icon: const Icon(Icons.tune_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: travelBorder),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: _editSearch,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.alt_route_rounded, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${origin.name(_english)} → ${destination?.name(_english) ?? _t('Бүх чиглэл', 'All destinations')}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                travelDateLabel(widget.search.date, _english),
                                style: const TextStyle(
                                  color: travelMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.expand_more_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _query,
              onChanged: widget.search.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: flights
                    ? _t('Чиглэл хайх', 'Search destinations')
                    : _t('Газар, тээвэр хайх', 'Search a place or transport'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: _t('Арилгах', 'Clear'),
                        onPressed: () => widget.search.setQuery(''),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ModeChip(
                    label: _t('Бүгд', 'All'),
                    selected: widget.search.mode == null,
                    onTap: () => widget.search.setMode(null),
                  ),
                  for (final mode in TravelMode.values)
                    _ModeChip(
                      label: travelModeName(mode, _english),
                      selected: widget.search.mode == mode,
                      icon: travelModeIcon(mode),
                      onTap: () => widget.search.setMode(mode),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final sort in TravelSort.values)
                  ChoiceChip(
                    label: Text(switch (sort) {
                      TravelSort.fastest => _t('Хугацаа ↑', 'Shortest first'),
                      TravelSort.cheapest => _t('Үнэ ↑', 'Price: low to high'),
                      TravelSort.departure => _t(
                        'Явах цаг ↑',
                        'Departure time',
                      ),
                    }, style: const TextStyle(fontSize: 11)),
                    selected: widget.search.sort == sort,
                    onSelected: (_) => widget.search.setSort(sort),
                    showCheckmark: false,
                    selectedColor: travelLime,
                    backgroundColor: Colors.transparent,
                    side: BorderSide(
                      color: widget.search.sort == sort
                          ? travelLime
                          : travelBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    visualDensity: VisualDensity.standard,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            TravelSampleNotice(english: _english),
            const SizedBox(height: 15),
            Text(
              flights
                  ? _t(
                      '${results.length} жишээ нислэг',
                      '${results.length} sample flights',
                    )
                  : _t(
                      '${results.length} жишээ сонголт',
                      '${results.length} sample options',
                    ),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: travelInk,
              ),
            ),
            const SizedBox(height: 12),
            if (results.isEmpty && flights)
              FlightEmptyState(
                english: _english,
                onReset: () {
                  _query.clear();
                  widget.search.configure(
                    originId: 'ub',
                    destinationId: null,
                    mode: TravelMode.flight,
                    date: widget.search.date,
                  );
                },
              )
            else if (results.isEmpty)
              _EmptyJourneys(
                english: _english,
                onReset: () {
                  _query.clear();
                  widget.search.configure(
                    originId: 'ub',
                    destinationId: null,
                    date: widget.search.date,
                  );
                },
              )
            else
              for (final journey in results)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: TravelJourneyCard(
                    journey: journey,
                    store: widget.store,
                    date: widget.search.date,
                    fastest:
                        widget.search.sort == TravelSort.fastest &&
                        results.length > 1 &&
                        journey == results.first,
                  ),
                ),
            const SizedBox(height: 6),
            Text(
              flights
                  ? _t(
                      'Нислэгийн үнэ нэг хүний жишээ дүн. Огноо нь жишээ хуваарийг харуулна; бодит хуваарь, суудлын боломжийг шалгахгүй.',
                      'Flight fares are sample amounts per person. Dates illustrate the sample schedule; live schedules and seats are not checked.',
                    )
                  : _t(
                      'Үнэ: бусад тээвэрт нэг хүний, автомашинд бүтэн машины жишээ дүн. Суудал болон захиалгын боломжийг шалгахгүй.',
                      'Fares are per person; car prices are per vehicle. Seat availability is not checked.',
                    ),
              style: const TextStyle(
                fontSize: 12,
                color: travelMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? Colors.white : travelInk,
        ),
      ),
      avatar: icon == null
          ? null
          : Icon(icon, size: 16, color: selected ? travelLime : travelInk),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: travelInk,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? travelInk : travelBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    ),
  );
}

class TravelJourneyCard extends StatelessWidget {
  const TravelJourneyCard({
    super.key,
    required this.journey,
    required this.store,
    required this.date,
    this.fastest = false,
  });
  final TravelJourney journey;
  final TravelStore store;
  final DateTime date;
  final bool fastest;

  @override
  Widget build(BuildContext context) {
    final english = store.english;
    final saved = store.savedJourneyIds.contains(journey.id);
    if (journey.mode == TravelMode.flight) {
      return FlightJourneyCard(
        journey: journey,
        date: date,
        english: english,
        saved: saved,
        fastest: fastest,
        onOpen: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TravelJourneyDetailPage(
              journey: journey,
              store: store,
              date: date,
            ),
          ),
        ),
        onSave: store.isSaving
            ? null
            : () async {
                if (!await store.toggleSaved(journey.id) && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        store.error ??
                            travelText(
                              english,
                              'Хадгалж чадсангүй.',
                              'Could not save.',
                            ),
                      ),
                    ),
                  );
                }
              },
      );
    }
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: travelBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TravelJourneyDetailPage(
              journey: journey,
              store: store,
              date: date,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF2E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(travelModeIcon(journey.mode), size: 15),
                        const SizedBox(width: 5),
                        Text(
                          travelModeName(journey.mode, english),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  if (fastest)
                    Expanded(
                      child: Text(
                        travelText(english, 'ХАМГИЙН БОГИНО', 'SHORTEST'),
                        style: const TextStyle(
                          color: Color(0xFF547348),
                          fontSize: 8,
                          letterSpacing: .7,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  IconButton(
                    onPressed: store.isSaving
                        ? null
                        : () async {
                            final ok = await store.toggleSaved(journey.id);
                            if (!ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    store.error ??
                                        travelText(
                                          english,
                                          'Хадгалж чадсангүй.',
                                          'Could not save.',
                                        ),
                                  ),
                                ),
                              );
                            }
                          },
                    tooltip: saved
                        ? travelText(
                            english,
                            'Хадгалснаас хасах',
                            'Remove from saved',
                          )
                        : travelText(
                            english,
                            'Аяллыг хадгалах',
                            'Save journey',
                          ),
                    icon: Icon(
                      saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 21,
                      color: travelInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          journey.departureLabel,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          journey.origin.name(english),
                          style: const TextStyle(
                            fontSize: 11,
                            color: travelMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Column(
                        children: [
                          Text(
                            journey.durationLabel(english),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Row(
                            children: [
                              Icon(
                                Icons.circle_outlined,
                                size: 7,
                                color: travelMuted,
                              ),
                              Expanded(
                                child: Divider(height: 1, color: travelBorder),
                              ),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 10,
                                color: travelMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            travelText(
                              english,
                              'Жишээ хугацаа',
                              'Sample duration',
                            ),
                            style: const TextStyle(
                              fontSize: 8,
                              color: travelMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              journey.arrivalLabel,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.8,
                              ),
                            ),
                            if (journey.arrivalDayOffset > 0)
                              Text(
                                ' +${journey.arrivalDayOffset}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: travelMuted,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          journey.destination.name(english),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            color: travelMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 26, color: travelBorder),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          journey.operatorName(english),
                          style: const TextStyle(
                            fontSize: 10,
                            color: travelMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          travelText(
                            english,
                            'Жишээ хуваарь',
                            'Sample schedule',
                          ),
                          style: const TextStyle(
                            fontSize: 9,
                            color: travelMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatTugrik(journey.price),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4,
                        ),
                      ),
                      Text(
                        journey.mode == TravelMode.car
                            ? travelText(
                                english,
                                'машин / жишээ үнэ',
                                'vehicle / sample fare',
                              )
                            : travelText(
                                english,
                                'хүн / жишээ үнэ',
                                'person / sample fare',
                              ),
                        style: const TextStyle(fontSize: 9, color: travelMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SavedJourneysPage extends StatelessWidget {
  const SavedJourneysPage({
    super.key,
    required this.store,
    required this.onExplore,
  });
  final TravelStore store;
  final VoidCallback onExplore;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final english = store.english;
      final saved = travelJourneys
          .where((journey) => store.savedJourneyIds.contains(journey.id))
          .toList();
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
          children: [
            Text(
              travelText(english, 'ТАНЫ АЯЛЛЫН САН', 'YOUR LITTLE TRAVEL LIST'),
              style: const TextStyle(
                color: travelMuted,
                fontSize: 10,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              travelText(english, 'Хадгалсан аяллууд', 'Saved journeys'),
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 30,
                letterSpacing: -.8,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              travelText(
                english,
                'Таалагдсан хувилбаруудаа нэг дор.',
                'Keep your favourite options close.',
              ),
              style: const TextStyle(fontSize: 13, color: travelMuted),
            ),
            const SizedBox(height: 24),
            if (saved.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: travelBorder),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: const BoxDecoration(
                        color: travelLime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bookmarks_outlined, size: 30),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      travelText(
                        english,
                        'Дараагийн аяллаа хадгалаарай',
                        'A journey worth keeping',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      travelText(
                        english,
                        'Аяллын карт дээрх хавчуургын дүрсийг дараарай. Бүртгэлгүйгээр энэ төхөөрөмж дээр хадгална.',
                        'Tap the bookmark on a journey card. Save on this device without an account.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: travelMuted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: onExplore,
                      child: Text(
                        travelText(english, 'Аялал хайх', 'Find a journey'),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              TravelSampleNotice(english: english),
              const SizedBox(height: 16),
              for (final journey in saved)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: TravelJourneyCard(
                    journey: journey,
                    store: store,
                    date: DateUtilsWithoutMaterial.today(),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            Text(
              travelText(
                english,
                'Хадгалсан зүйл нь жишээ маршрутын лавлагаа. Тасалбар эсвэл сонгосон өдрийн захиалга биш.',
                'Saved items are sample route references. They are not tickets or reservations for a selected date.',
              ),
              style: const TextStyle(
                color: travelMuted,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class TravelJourneyDetailPage extends StatelessWidget {
  const TravelJourneyDetailPage({
    super.key,
    required this.journey,
    required this.store,
    required this.date,
  });
  final TravelJourney journey;
  final TravelStore store;
  final DateTime date;

  String? get _operatorUrl => switch (journey.mode) {
    TravelMode.bus => 'https://eticket.transdep.mn/',
    TravelMode.train => 'https://eticket.ubtz.mn/',
    TravelMode.flight => 'https://www.hunnuair.com/en',
    TravelMode.car => null,
  };

  Future<void> _openOperator(BuildContext context) async {
    try {
      if (!await launchUrl(
        Uri.parse(_operatorUrl!),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('Cannot open operator');
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              travelText(
                store.english,
                'Сайтыг нээж чадсангүй. Интернэт холболтоо шалгаарай.',
                'Could not open the website. Check your connection.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final english = store.english;
      final saved = store.savedJourneyIds.contains(journey.id);
      final arrivalDate = DateTime(
        date.year,
        date.month,
        date.day + journey.arrivalDayOffset,
      );
      final flight = journey.mode == TravelMode.flight;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            flight
                ? travelText(english, 'Нислэгийн дэлгэрэнгүй', 'Flight details')
                : travelText(english, 'Аяллын дэлгэрэнгүй', 'Journey details'),
            style: const TextStyle(fontSize: 16),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  if (flight) ...[
                    Semantics(
                      header: true,
                      child: Text(
                        '${journey.origin.name(english)}\n→ ${journey.destination.name(english)}',
                        style: const TextStyle(
                          color: travelInk,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          letterSpacing: -.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    TravelSampleNotice(english: english),
                    const SizedBox(height: 18),
                    FlightJourneyOverview(
                      journey: journey,
                      date: date,
                      english: english,
                    ),
                    const SizedBox(height: 18),
                    FlightPreparationNotice(english: english),
                  ] else ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        height: 170,
                        child: SteppeLandscape(
                          variant: journey.destinationId == 'dalanzadgad'
                              ? 2
                              : journey.destinationId == 'murun'
                              ? 1
                              : 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '${journey.origin.name(english)}\n→ ${journey.destination.name(english)}',
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 32,
                        height: 1.2,
                        letterSpacing: -.7,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(travelModeIcon(journey.mode), size: 20),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '${travelModeName(journey.mode, english)} · ${journey.operatorName(english)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: travelMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    TravelSampleNotice(english: english),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: travelBorder),
                      ),
                      child: Column(
                        children: [
                          _DetailStop(
                            title: journey.origin.name(english),
                            date: travelDateLabel(date, english),
                            time: journey.departureLabel,
                            first: true,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              children: [
                                const SizedBox(width: 7),
                                Container(
                                  height: 32,
                                  width: 1,
                                  color: travelBorder,
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Text(
                                    '${journey.durationLabel(english)} · ${travelText(english, 'жишээ хугацаа', 'sample duration')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: travelMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _DetailStop(
                            title: journey.destination.name(english),
                            date: travelDateLabel(arrivalDate, english),
                            time: journey.arrivalLabel,
                            first: false,
                          ),
                          const Divider(height: 36, color: travelBorder),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  travelText(
                                    english,
                                    'Жишээ үнэ',
                                    'Sample fare',
                                  ),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatTugrik(journey.price),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    journey.mode == TravelMode.car
                                        ? travelText(
                                            english,
                                            'нэг машинд',
                                            'per vehicle',
                                          )
                                        : travelText(
                                            english,
                                            'нэг хүнд',
                                            'per person',
                                          ),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: travelMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      travelText(english, 'Аялахаасаа өмнө', 'Before you go'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      journey.note(english),
                      style: const TextStyle(
                        fontSize: 13,
                        color: travelMuted,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      travelText(
                        english,
                        'Явах цаг, буудал/терминал, ачааны нөхцөл, замын байдал болон тасалбарын үнийг оператороос баталгаажуулаарай.',
                        'Confirm departure time, station or terminal, baggage rules, road conditions and the fare with your operator.',
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: travelMuted,
                        height: 1.6,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (_operatorUrl != null)
                    FilledButton.icon(
                      onPressed: () => _openOperator(context),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(
                        travelText(
                          english,
                          'Операторын сайт үзэх',
                          'Visit operator website',
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: store.isSaving
                        ? null
                        : () async {
                            if (!await store.toggleSaved(journey.id) &&
                                context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    store.error ??
                                        travelText(
                                          english,
                                          'Хадгалж чадсангүй.',
                                          'Could not save.',
                                        ),
                                  ),
                                ),
                              );
                            }
                          },
                    icon: Icon(
                      saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 18,
                    ),
                    label: Text(
                      saved
                          ? travelText(
                              english,
                              'Хадгалснаас хасах',
                              'Remove from saved',
                            )
                          : travelText(
                              english,
                              'Аяллыг хадгалах',
                              'Save journey',
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    travelText(
                      english,
                      'Энэ апп тасалбар захиалахгүй. Операторын сайтаас бодит хуваарь болон төлбөрийн нөхцөлийг шалгана.',
                      'This app does not book tickets. Check actual schedules and payment terms on the operator website.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: travelMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _DetailStop extends StatelessWidget {
  const _DetailStop({
    required this.title,
    required this.date,
    required this.time,
    required this.first,
  });
  final String title;
  final String date;
  final String time;
  final bool first;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        first ? Icons.trip_origin_rounded : Icons.location_on_rounded,
        size: 17,
      ),
      const SizedBox(width: 17),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              date,
              style: const TextStyle(fontSize: 11, color: travelMuted),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Text(
        time,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _EmptyJourneys extends StatelessWidget {
  const _EmptyJourneys({required this.english, required this.onReset});
  final bool english;
  final VoidCallback onReset;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 30),
    child: Column(
      children: [
        const Icon(Icons.route_outlined, size: 42, color: travelMuted),
        const SizedBox(height: 16),
        Text(
          travelText(
            english,
            'Энэ хайлтад жишээ аялал алга',
            'No sample journeys found',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          travelText(
            english,
            'Өөр газар эсвэл тээврийн төрөл сонгоорой. Бүх Монголын бодит хуваарь хараахан холбогдоогүй.',
            'Try another destination or transport. Nationwide live schedules are not connected yet.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 12, height: 1.5),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: onReset,
          child: Text(
            travelText(
              english,
              'Улаанбаатараас бүх чиглэл',
              'All routes from Ulaanbaatar',
            ),
          ),
        ),
      ],
    ),
  );
}

class _SearchSelection {
  const _SearchSelection(this.origin, this.destination, this.date);
  final String origin;
  final String? destination;
  final DateTime date;
}

class _SearchSheet extends StatefulWidget {
  const _SearchSheet({required this.search, required this.english});
  final TravelSearch search;
  final bool english;
  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  late String _origin;
  late String _destination;
  late DateTime _date;
  String? _error;
  String _t(String mn, String en) => travelText(widget.english, mn, en);
  @override
  void initState() {
    super.initState();
    _origin = widget.search.originId;
    _destination = widget.search.destinationId ?? '__all';
    _date = widget.search.date;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t('Аяллын хайлт', 'Plan a journey'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _origin,
            isExpanded: true,
            decoration: InputDecoration(labelText: _t('Хаанаас', 'From')),
            items: [
              for (final place in travelPlaces)
                DropdownMenuItem(
                  value: place.id,
                  child: Text(place.name(widget.english)),
                ),
            ],
            onChanged: (value) => setState(() {
              _origin = value!;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _destination,
            isExpanded: true,
            decoration: InputDecoration(labelText: _t('Хаашаа', 'To')),
            items: [
              DropdownMenuItem(
                value: '__all',
                child: Text(_t('Бүх чиглэл', 'All destinations')),
              ),
              for (final place in travelPlaces)
                DropdownMenuItem(
                  value: place.id,
                  child: Text(place.name(widget.english)),
                ),
            ],
            onChanged: (value) => setState(() {
              _destination = value!;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(travelDateLabel(_date, widget.english)),
            trailing: const Icon(Icons.expand_more_rounded),
            onTap: () async {
              final today = DateUtilsWithoutMaterial.today();
              final picked = await showDatePicker(
                context: context,
                initialDate: _date.isBefore(today) ? today : _date,
                firstDate: today,
                lastDate: today.add(const Duration(days: 365)),
              );
              if (mounted && picked != null) setState(() => _date = picked);
            },
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (_origin == _destination) {
                  setState(
                    () => _error = _t(
                      'Хоёр өөр газар сонгоно уу.',
                      'Choose two different places.',
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  _SearchSelection(
                    _origin,
                    _destination == '__all' ? null : _destination,
                    _date,
                  ),
                );
              },
              child: Text(_t('Сонголтуудыг харах', 'See travel options')),
            ),
          ),
        ],
      ),
    ),
  );
}
