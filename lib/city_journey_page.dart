import 'package:flutter/material.dart';

import 'discovery_data.dart';
import 'journey_domain.dart';
import 'map_source.dart';
import 'traffic_page.dart';
import 'transit_data.dart';
import 'transit_pages.dart' show TransitMap;
import 'travel_store.dart';
import 'travel_ui.dart';

class CityJourneyPage extends StatefulWidget {
  const CityJourneyPage({
    super.key,
    required this.store,
    required this.onStart,
    this.originId = 'dragon',
    this.destinationId = 'sukhbaatar',
    this.mapSource = const OpenStreetMapSource(),
    this.repository = const SampleJourneyRepository(),
  });
  final TravelStore store;
  final String originId;
  final String destinationId;
  final ValueChanged<JourneyEstimate> onStart;
  final MapSource mapSource;
  final JourneyRepository repository;
  @override
  State<CityJourneyPage> createState() => _CityJourneyPageState();
}

class _CityJourneyPageState extends State<CityJourneyPage> {
  late String _origin;
  late String _destination;
  DateTime _departure = DateTime.now();
  RoutePriority _priority = RoutePriority.fastest;
  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);
  @override
  void initState() {
    super.initState();
    _readEndpoints();
  }

  @override
  void didUpdateWidget(covariant CityJourneyPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originId != widget.originId ||
        oldWidget.destinationId != widget.destinationId) {
      _readEndpoints();
    }
  }

  void _readEndpoints() {
    _origin = stopById(widget.originId)?.id ?? 'dragon';
    _destination = stopById(widget.destinationId)?.id ?? 'sukhbaatar';
  }

  Future<void> _pickDeparture() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: _departure.isBefore(firstDate) ? firstDate : _departure,
      firstDate: firstDate,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_departure),
    );
    if (time != null && mounted) {
      setState(
        () => _departure = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  Widget _endpoint(
    String label,
    String value,
    IconData icon,
    ValueChanged<String> changed,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value'),
    initialValue: value,
    isExpanded: true,
    style: const TextStyle(
      color: travelInk,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: travelBlue),
    ),
    items: [
      for (final stop in demoStops)
        DropdownMenuItem(
          value: stop.id,
          child: Text(
            cityStopName(stop.id, _english),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (value) {
      if (value != null) changed(value);
    },
  );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final plans = rankJourneys(
        widget.repository.find(_origin, _destination, departure: _departure),
        _priority,
      );
      return ListView(
        key: const PageStorageKey('city-planning'),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: travelBorder),
            ),
            child: Column(
              children: [
                _endpoint(
                  _t('Хаанаас', 'From'),
                  _origin,
                  Icons.trip_origin_rounded,
                  (v) => setState(() => _origin = v),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: _t('Чиглэл солих', 'Swap origin and destination'),
                    onPressed: () => setState(() {
                      final old = _origin;
                      _origin = _destination;
                      _destination = old;
                    }),
                    icon: const Icon(
                      Icons.swap_vert_rounded,
                      color: travelBlue,
                    ),
                  ),
                ),
                _endpoint(
                  _t('Хаашаа', 'To'),
                  _destination,
                  Icons.location_on_outlined,
                  (v) => setState(() => _destination = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _pickDeparture,
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(
                          '${travelDateLabel(_departure, _english)} · ${journeyClock(_departure)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _departure = DateTime.now()),
                      child: Text(_t('Одоо', 'Now')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CitySampleNotice(english: _english),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final priority in RoutePriority.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(
                        _priorityName(priority, _english),
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _priority == priority,
                      selectedColor: travelLime,
                      onSelected: (_) => setState(() => _priority = priority),
                    ),
                  ),
              ],
            ),
          ),
          if (_priority == RoutePriority.lowestCost &&
              plans.isNotEmpty &&
              plans.every((plan) => !plan.fare.available))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _t(
                  'Тариф баталгаажаагүй тул үнээр ялгах боломжгүй. Ижил үед хугацаагаар эрэмбэлнэ.',
                  'Fares are unavailable, so price cannot distinguish these options. Duration breaks ties.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: travelMuted,
                  height: 1.5,
                ),
              ),
            ),
          if (_priority == RoutePriority.leastWalking)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _t(
                  'Энэ жишээнд бүх хувилбарын алхалт ижил: 400 м, 7 мин.',
                  'Every option uses the same walking fixture: 400 m, 7 min.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: travelMuted,
                  height: 1.5,
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (plans.isEmpty)
            TransitEmptyState(
              title: _origin == _destination
                  ? _t(
                      'Нэг газар сонгосон байна',
                      'Start and destination are the same',
                    )
                  : _t(
                      'Жишээ сүлжээнд зам олдсонгүй',
                      'No route in the sample network',
                    ),
              message: _t(
                'Өөр хоёр газар сонгоорой. Энэ демо найман газар, нэг чиглэлтэй зохиомол шугамуудтай.',
                'Choose another pair. This demo contains eight places and fictional one-way services.',
              ),
            ),
          if (plans.isNotEmpty) ...[
            Text(
              _t(
                '${plans.length} жишээ хувилбар',
                '${plans.length} sample options',
              ),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < plans.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RouteCard(
                  key: ValueKey('city-route-$index'),
                  estimate: plans[index],
                  english: _english,
                  first: index == 0,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CityRouteDetailsPage(
                        estimate: plans[index],
                        english: _english,
                        mapSource: widget.mapSource,
                        onStart: widget.onStart,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      );
    },
  );
}

String cityStopName(String id, bool english) =>
    discoveryPlaceById(id)?.name(english) ?? stopById(id)?.name ?? id;
String journeyClock(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
String journeyArrivalLabel(JourneyEstimate estimate) {
  final start = estimate.departure;
  final end = estimate.arrival;
  final days = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
  return '${journeyClock(end)}${days > 0 ? ' (+$days)' : ''}';
}

String _priorityName(RoutePriority p, bool en) => switch (p) {
  RoutePriority.fastest => travelText(en, 'Хурдан', 'Fastest'),
  RoutePriority.fewestTransfers => travelText(
    en,
    'Цөөн дамжих',
    'Fewer transfers',
  ),
  RoutePriority.leastWalking => travelText(en, 'Бага алхах', 'Less walking'),
  RoutePriority.lowestCost => travelText(en, 'Хямд', 'Lowest cost'),
};
String fareLabel(FareQuote fare, bool en) => !fare.available
    ? travelText(en, 'Үнэ тодорхойгүй', 'Fare unavailable')
    : '${fare.demonstration ? travelText(en, 'Жишээ: ', 'Demo: ') : ''}${fare.amount}₮';

class CitySampleNotice extends StatelessWidget {
  const CitySampleNotice({super.key, required this.english});
  final bool english;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: travelLime,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.science_outlined, size: 19, color: travelBlue),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            travelText(
              english,
              'ЖИШЭЭ ӨГӨГДӨЛ · Д:1–Д:4 нь зохиомол. Алхалт, хүлээлт, хугацаа нь туршилтын тооцоо. Бодит GPS, ирэх цаг, тариф холбогдоогүй.',
              'SAMPLE DATA · Д:1–Д:4 are fictional. Walking, waiting and travel times are fixtures. Live GPS, arrivals and verified fares are not connected.',
            ),
            style: const TextStyle(fontSize: 11, height: 1.5, color: travelInk),
          ),
        ),
      ],
    ),
  );
}

class TransitEmptyState extends StatelessWidget {
  const TransitEmptyState({
    super.key,
    required this.title,
    required this.message,
  });
  final String title, message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: travelBorder),
    ),
    child: Column(
      children: [
        const Icon(Icons.alt_route_rounded, size: 32, color: travelBlue),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 13, height: 1.5),
        ),
      ],
    ),
  );
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    super.key,
    required this.estimate,
    required this.english,
    required this.first,
    required this.onTap,
  });
  final JourneyEstimate estimate;
  final bool english, first;
  final VoidCallback? onTap;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: first ? travelBlue : travelBorder,
        width: first ? 1.5 : 1,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _t(
                      '${estimate.totalMinutes} мин',
                      '${estimate.totalMinutes} min',
                    ),
                    style: const TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                Text(
                  _t(
                    'Очих ≈ ${journeyArrivalLabel(estimate)}',
                    'Arrive ≈ ${journeyArrivalLabel(estimate)}',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.alt_route_rounded,
                  color: travelBlue,
                  size: 22,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${cityStopName(estimate.plan.legs.first.from.id, english)} → '
                    '${cityStopName(estimate.plan.legs.last.to.id, english)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final leg in estimate.plan.legs)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: travelLime,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _t('Автобус ${leg.route.code}', 'Bus ${leg.route.code}'),
                      style: const TextStyle(
                        color: travelBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _t(
                '${estimate.stopCount} буудал · ${estimate.transfers} дамжих',
                '${estimate.stopCount} stops · ${estimate.transfers} transfers',
              ),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 7),
            Text(
              _t(
                'Алхах ${estimate.walkingMinutes} мин · ${estimate.walkingMeters} м  |  Хүлээх ${estimate.waitingMinutes} мин',
                'Walk ${estimate.walkingMinutes} min · ${estimate.walkingMeters} m  |  Wait ${estimate.waitingMinutes} min',
              ),
              style: const TextStyle(
                color: travelMuted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const Divider(height: 26),
            Row(
              children: [
                Expanded(
                  child: Text(
                    fareLabel(estimate.fare, english),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: travelBlue,
                    size: 20,
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              _t(
                'Найдвартай байдлыг хэмжээгүй · Жишээ',
                'Reliability unmeasured · Sample',
              ),
              style: const TextStyle(color: travelMuted, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
}

class CityRouteDetailsPage extends StatelessWidget {
  const CityRouteDetailsPage({
    super.key,
    required this.estimate,
    required this.english,
    required this.onStart,
    this.mapSource = const OpenStreetMapSource(),
  });
  final JourneyEstimate estimate;
  final bool english;
  final MapSource mapSource;
  final ValueChanged<JourneyEstimate> onStart;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) {
    final stops = <TransitStop>[];
    for (final leg in estimate.plan.legs) {
      for (final id in leg.stopIds) {
        final stop = stopById(id);
        if (stop != null && (stops.isEmpty || stops.last.id != id)) {
          stops.add(stop);
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(_t('Аяллын дэлгэрэнгүй', 'Journey details'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${cityStopName(stops.first.id, english)} → ${cityStopName(stops.last.id, english)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              CitySampleNotice(english: english),
              const SizedBox(height: 18),
              _RouteCard(
                estimate: estimate,
                english: english,
                first: false,
                onTap: null,
              ),
              const SizedBox(height: 16),
              if (mapSource.tilesEnabled) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 220,
                    child: TransitMap(
                      stops: stops,
                      connectStops: true,
                      mapSource: mapSource,
                      accentColor: travelBlue,
                      labelText: _t('Буудлын бүдүүвч', 'Ordered-stop diagram'),
                      onStop: (stop) =>
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(cityStopName(stop.id, english)),
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _t(
                    'Шугам нь буудлын дараалал; авто зам дагасан навигац биш.',
                    'Lines show stop order, not street-following navigation.',
                  ),
                  style: const TextStyle(fontSize: 11, color: travelMuted),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                _t('Явах дараалал', 'Journey timeline'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final step in estimate.steps)
                _TimelineStep(step: step, english: english),
              const SizedBox(height: 18),
              Text(
                _t('Хугацааны задаргаа', 'Time breakdown'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _t(
                  'Алхах ${estimate.walkingMinutes} + хүлээх ${estimate.waitingMinutes} + суух ${estimate.ridingMinutes} + дамжих ${estimate.transferMinutes} = ${estimate.totalMinutes} мин',
                  'Walk ${estimate.walkingMinutes} + wait ${estimate.waitingMinutes} + ride ${estimate.ridingMinutes} + transfer ${estimate.transferMinutes} = ${estimate.totalMinutes} min',
                ),
                style: const TextStyle(fontSize: 13, height: 1.6),
              ),
              const SizedBox(height: 12),
              Text(
                fareLabel(estimate.fare, english),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                _t(
                  'Албан ёсны тариф, дамжин суух дүрэм баталгаажаагүй. Хэтэвчнээс автоматаар мөнгө хасахгүй.',
                  'Official tariffs and transfer rules are unverified. Starting this journey does not debit the wallet.',
                ),
                style: const TextStyle(
                  color: travelMuted,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TrafficPage(
                      english: english,
                      baseMinutes: estimate.ridingMinutes,
                    ),
                  ),
                ),
                icon: const Icon(Icons.bar_chart_rounded),
                label: Text(
                  _t(
                    'Жишээ түгжрэлийг харьцуулах',
                    'Compare synthetic traffic',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: FilledButton.icon(
            key: const ValueKey('start-sample-journey'),
            onPressed: () => onStart(estimate),
            icon: const Icon(Icons.navigation_rounded),
            label: Text(_t('Жишээ аялал эхлүүлэх', 'Start sample journey')),
          ),
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({required this.step, required this.english});
  final JourneyStep step;
  final bool english;
  String _t(String mn, String en) => travelText(english, mn, en);
  @override
  Widget build(BuildContext context) {
    final icon = switch (step.kind) {
      JourneyStepKind.walk => Icons.directions_walk_rounded,
      JourneyStepKind.wait => Icons.schedule_rounded,
      JourneyStepKind.ride => Icons.directions_bus_rounded,
      JourneyStepKind.transfer => Icons.transfer_within_a_station_rounded,
    };
    final title = switch (step.kind) {
      JourneyStepKind.walk => _t(
        'Алхах · ${step.distanceMeters} м',
        'Walk · ${step.distanceMeters} m',
      ),
      JourneyStepKind.wait => _t('Жишээ хүлээлт', 'Sample wait'),
      JourneyStepKind.ride => _t(
        '${step.routeCode} · ${step.stopIds.length - 1} буудал',
        '${step.routeCode} · ${step.stopIds.length - 1} stops',
      ),
      JourneyStepKind.transfer => _t('Дамжин суух', 'Transfer'),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: travelBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: travelBlue, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title · ${step.minutes} ${_t('мин', 'min')}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                if (step.kind == JourneyStepKind.ride) ...[
                  for (var i = 0; i < step.stopIds.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        '${i == 0
                            ? _t('Суух: ', 'Board: ')
                            : i == step.stopIds.length - 1
                            ? _t('Буух: ', 'Exit: ')
                            : '• '}${cityStopName(step.stopIds[i], english)}',
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                    ),
                ] else
                  Text(
                    step.toStopId != null
                        ? cityStopName(step.toStopId!, english)
                        : _t(
                            'Буух буудлаас очих газар хүртэл',
                            'Exit stop to destination',
                          ),
                    style: const TextStyle(fontSize: 12, color: travelMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
