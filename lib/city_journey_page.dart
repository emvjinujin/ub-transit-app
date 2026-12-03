import 'package:flutter/material.dart';

import 'discovery_data.dart';
import 'journey_domain.dart';
import 'map_source.dart';
import 'traffic_page.dart';
import 'transit_data.dart';
import 'transit_pages.dart' show TransitMap;
import 'travel_motion.dart';
import 'travel_store.dart';
import 'travel_ui.dart';

// Colours that identify each kind of journey step, used consistently on the
// cards, the proportional bar and the detailed timeline.
const _walkColor = Color(0xFF8A8F98);
const _waitColor = Color(0xFFC9CDD3);
const _rideColor = travelBlue;
const _transferColor = Color(0xFFF2A93B);

Color _stepColor(JourneyStepKind kind) => switch (kind) {
  JourneyStepKind.walk => _walkColor,
  JourneyStepKind.wait => _waitColor,
  JourneyStepKind.ride => _rideColor,
  JourneyStepKind.transfer => _transferColor,
};

IconData _stepIcon(JourneyStepKind kind) => switch (kind) {
  JourneyStepKind.walk => Icons.directions_walk_rounded,
  JourneyStepKind.wait => Icons.hourglass_bottom_rounded,
  JourneyStepKind.ride => Icons.directions_bus_rounded,
  JourneyStepKind.transfer => Icons.transfer_within_a_station_rounded,
};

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
  bool _leaveNow = true;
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
      helpText: _t('Явах өдөр', 'Departure date'),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_departure),
      helpText: _t('Явах цаг', 'Departure time'),
    );
    if (time != null && mounted) {
      setState(() {
        _leaveNow = false;
        _departure = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
      });
    }
  }

  Future<void> _pickStop(bool origin) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      sheetAnimationStyle: travelSheetAnimation,
      builder: (context) => _StopPickerSheet(
        english: _english,
        title: origin
            ? _t('Хаанаас явах вэ?', 'Where from?')
            : _t('Хаашаа явах вэ?', 'Where to?'),
        selected: origin ? _origin : _destination,
        disabled: origin ? _destination : _origin,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => origin ? _origin = picked : _destination = picked);
  }

  void _swap() => setState(() {
    final old = _origin;
    _origin = _destination;
    _destination = old;
  });

  void _showSampleInfo() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    sheetAnimationStyle: travelSheetAnimation,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.xl,
          0,
          Space.xl,
          Space.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t('Энэ мэдээлэл хаанаас вэ?', 'Where does this come from?'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: Space.md),
            CitySampleNotice(english: _english),
            const SizedBox(height: Space.md),
            Text(
              _t(
                'Цаг, хугацаа нь төлөвлөхөд туслах ойролцоо тооцоо. Бодит автобусны байршил, ирэх цагийг харуулахгүй.',
                'Times are planning estimates, not live bus positions or arrivals.',
              ),
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final departure = _leaveNow ? DateTime.now() : _departure;
      final plans = rankJourneys(
        widget.repository.find(_origin, _destination, departure: departure),
        _priority,
      );
      return ListView(
        key: const PageStorageKey('city-planning'),
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.md,
          Space.page,
          Space.xl,
        ),
        children: [
          _RoutePicker(
            english: _english,
            origin: cityStopName(_origin, _english),
            destination: cityStopName(_destination, _english),
            onOrigin: () => _pickStop(true),
            onDestination: () => _pickStop(false),
            onSwap: _swap,
          ),
          const SizedBox(height: Space.md),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                TravelChip(
                  label: _leaveNow
                      ? _t('Одоо явах', 'Leave now')
                      : '${travelShortDate(_departure, _english)} · ${journeyClock(_departure)}',
                  icon: Icons.schedule_rounded,
                  dropdown: true,
                  selected: !_leaveNow,
                  onTap: _pickDeparture,
                ),
                if (!_leaveNow) ...[
                  const SizedBox(width: Space.sm),
                  TravelChip(
                    label: _t('Одоо', 'Now'),
                    icon: Icons.close_rounded,
                    onTap: () => setState(() => _leaveNow = true),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.lg),
          Text(
            _t('Юуг чухалчлах вэ?', 'What matters most?'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: travelMuted,
            ),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final priority in RoutePriority.values)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: TravelChip(
                      label: _priorityName(priority, _english),
                      icon: _priorityIcon(priority),
                      selected: _priority == priority,
                      onTap: () => setState(() => _priority = priority),
                    ),
                  ),
              ],
            ),
          ),
          if (_priorityHint(plans) case final hint?) ...[
            const SizedBox(height: Space.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: travelMuted,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 12,
                      color: travelMuted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Space.xl),
          if (plans.isEmpty)
            TransitEmptyState(
              title: _origin == _destination
                  ? _t(
                      'Эхлэх ба очих газар ижил байна',
                      'Start and destination are the same',
                    )
                  : _t(
                      'Энэ хоёр газрын хооронд зам алга',
                      'No route between these places',
                    ),
              message: _t(
                'Өөр газар сонгоорой. Демо сүлжээнд найман газар, нэг чиглэлтэй дөрвөн шугам бий.',
                'Choose another place. The demo network has eight places and four one-way lines.',
              ),
            ),
          if (plans.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    _t(
                      '${plans.length} хувилбар',
                      '${plans.length} ${plans.length == 1 ? 'option' : 'options'}',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showSampleInfo,
                  icon: const Icon(Icons.science_outlined, size: 16),
                  label: Text(
                    _t('Жишээ өгөгдөл', 'Sample data'),
                    style: const TextStyle(fontSize: 13),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: travelMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            for (var index = 0; index < plans.length; index++)
              FadeInUp(
                key: ValueKey(
                  'route-${_origin}-${_destination}-${_priority.name}-$index',
                ),
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: _RouteCard(
                    key: ValueKey('city-route-$index'),
                    estimate: plans[index],
                    english: _english,
                    badge: index == 0 && plans.length > 1
                        ? _bestLabel(_priority, _english)
                        : null,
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
              ),
          ],
        ],
      );
    },
  );

  String? _priorityHint(List<JourneyEstimate> plans) {
    if (plans.length < 2) return null;
    if (_priority == RoutePriority.lowestCost &&
        plans.every((plan) => !plan.fare.available)) {
      return _t(
        'Үнэ баталгаажаагүй тул хугацаагаар эрэмбэлэв.',
        'Fares are not verified yet, so options are sorted by time.',
      );
    }
    if (_priority == RoutePriority.leastWalking &&
        plans.map((p) => p.walkingMeters).toSet().length == 1) {
      return _t(
        'Бүх хувилбарт алхалт ижил тул хугацаагаар эрэмбэлэв.',
        'Walking is the same for every option, so they are sorted by time.',
      );
    }
    return null;
  }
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

IconData _priorityIcon(RoutePriority p) => switch (p) {
  RoutePriority.fastest => Icons.bolt_rounded,
  RoutePriority.fewestTransfers => Icons.linear_scale_rounded,
  RoutePriority.leastWalking => Icons.directions_walk_rounded,
  RoutePriority.lowestCost => Icons.savings_outlined,
};

String _bestLabel(RoutePriority p, bool en) => switch (p) {
  RoutePriority.fastest => travelText(en, 'Хамгийн хурдан', 'Fastest'),
  RoutePriority.fewestTransfers => travelText(
    en,
    'Хамгийн цөөн дамжих',
    'Fewest transfers',
  ),
  RoutePriority.leastWalking => travelText(
    en,
    'Хамгийн бага алхах',
    'Least walking',
  ),
  RoutePriority.lowestCost => travelText(en, 'Хамгийн хямд', 'Cheapest'),
};

String fareLabel(FareQuote fare, bool en) => !fare.available
    ? travelText(en, 'Үнэ тодорхойгүй', 'Fare unavailable')
    : '${fare.demonstration ? travelText(en, 'Жишээ: ', 'Demo: ') : ''}${fare.amount}₮';

String _min(int minutes, bool en) => travelText(en, '$minutes мин', '$minutes min');

/// Short plain-language summary of the first action to take.
String _firstAction(JourneyEstimate e, bool en) {
  final leg = e.plan.legs.first;
  final stop = cityStopName(leg.from.id, en);
  return travelText(
    en,
    '$stop буудлаас ${leg.route.code}-д суух · ${_min(e.waitingMinutes, en)} хүлээнэ',
    'Board ${leg.route.code} at $stop · ${e.waitingMinutes} min wait',
  );
}

String _transfersLabel(int transfers, bool en) => transfers == 0
    ? travelText(en, 'Шууд, дамжихгүй', 'Direct, no transfers')
    : travelText(
        en,
        '$transfers дамжих',
        '$transfers ${transfers == 1 ? 'transfer' : 'transfers'}',
      );

class CitySampleNotice extends StatelessWidget {
  const CitySampleNotice({super.key, required this.english});
  final bool english;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Space.md),
    decoration: BoxDecoration(
      color: travelSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.science_outlined, size: 18, color: travelMuted),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            travelText(
              english,
              'Жишээ өгөгдөл: Д:1–Д:4 шугам зохиомол. Алхалт, хүлээлт, хугацаа нь туршилтын тооцоо. Бодит GPS, ирэх цаг, тариф холбогдоогүй.',
              'Sample data: lines Д:1–Д:4 are fictional. Walking, waiting and travel times are estimates. Live GPS, arrivals and verified fares are not connected.',
            ),
            style: const TextStyle(fontSize: 12, height: 1.5, color: travelMuted),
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
    padding: const EdgeInsets.all(Space.xl),
    decoration: BoxDecoration(
      color: travelSoft,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.alt_route_rounded, size: 28, color: travelBlue),
        ),
        const SizedBox(height: Space.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: Space.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 14, height: 1.5),
        ),
      ],
    ),
  );
}

/// "From / To" box with a connector line and a swap button.
class _RoutePicker extends StatelessWidget {
  const _RoutePicker({
    required this.english,
    required this.origin,
    required this.destination,
    required this.onOrigin,
    required this.onDestination,
    required this.onSwap,
  });
  final bool english;
  final String origin, destination;
  final VoidCallback onOrigin, onDestination, onSwap;

  Widget _row(String label, String value, VoidCallback onTap) => Semantics(
    button: true,
    label: '$label: $value',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: travelMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.sm, Space.sm),
    decoration: BoxDecoration(
      color: travelChipGrey,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        // Origin dot — dotted connector — destination pin.
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: travelInk, width: 2.5),
              ),
            ),
            for (var i = 0; i < 4; i++)
              Container(
                width: 2,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 2),
                color: travelMuted.withValues(alpha: .5),
              ),
            const Icon(Icons.place_rounded, size: 18, color: travelBlue),
          ],
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            children: [
              _row(travelText(english, 'Хаанаас', 'From'), origin, onOrigin),
              const Divider(height: 1, color: Color(0xFFDCDEE2)),
              _row(
                travelText(english, 'Хаашаа', 'To'),
                destination,
                onDestination,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: travelText(english, 'Чиглэл солих', 'Swap origin and destination'),
          onPressed: onSwap,
          icon: const Icon(Icons.swap_vert_rounded, color: travelInk),
        ),
      ],
    ),
  );
}

class _StopPickerSheet extends StatefulWidget {
  const _StopPickerSheet({
    required this.english,
    required this.title,
    required this.selected,
    required this.disabled,
  });
  final bool english;
  final String title, selected, disabled;
  @override
  State<_StopPickerSheet> createState() => _StopPickerSheetState();
}

class _StopPickerSheetState extends State<_StopPickerSheet> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final stops = demoStops
        .where(
          (s) => q.isEmpty || cityStopName(s.id, widget.english).toLowerCase().contains(q),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.md),
            child: Text(
              widget.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: travelText(widget.english, 'Газар хайх', 'Search places'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: travelChipGrey,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.sm),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: Space.lg),
              children: [
                for (final stop in stops)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: Space.page),
                    enabled: stop.id != widget.disabled,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: travelChipGrey,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.directions_bus_outlined, size: 20),
                    ),
                    title: Text(
                      cityStopName(stop.id, widget.english),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      stop.id == widget.disabled
                          ? travelText(widget.english, 'Нөгөө цэгт сонгосон', 'Already chosen as the other end')
                          : [
                              for (final route in demoRoutes)
                                if (route.stopIds.contains(stop.id)) route.code,
                            ].join(' · '),
                      style: const TextStyle(fontSize: 12, color: travelMuted),
                    ),
                    trailing: stop.id == widget.selected
                        ? const Icon(Icons.check_circle_rounded, color: travelBlue)
                        : null,
                    onTap: () => Navigator.pop(context, stop.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Icons chained left to right: walk 4 › Д:1 › walk 3.
class _StepChain extends StatelessWidget {
  const _StepChain({required this.estimate, required this.english});
  final JourneyEstimate estimate;
  final bool english;
  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (final step in estimate.steps) {
      if (step.kind == JourneyStepKind.wait) continue;
      if (items.isNotEmpty) {
        items.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Icon(Icons.chevron_right_rounded, size: 16, color: travelMuted),
          ),
        );
      }
      items.add(switch (step.kind) {
        JourneyStepKind.ride => Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
          decoration: BoxDecoration(
            color: _rideColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.directions_bus_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 3),
              Text(
                step.routeCode ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        _ => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_stepIcon(step.kind), size: 18, color: _stepColor(step.kind)),
            Text(
              '${step.minutes}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: travelMuted,
              ),
            ),
          ],
        ),
      });
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: Space.xs,
      children: items,
    );
  }
}

/// A thin bar split by how long each step takes.
class _ProportionBar extends StatelessWidget {
  const _ProportionBar({required this.estimate});
  final JourneyEstimate estimate;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(
      height: 6,
      child: Row(
        children: [
          for (final (i, step) in estimate.steps.indexed)
            if (step.minutes > 0)
              Expanded(
                flex: step.minutes,
                child: Container(
                  margin: EdgeInsets.only(
                    right: i == estimate.steps.length - 1 ? 0 : 2,
                  ),
                  color: _stepColor(step.kind),
                ),
              ),
        ],
      ),
    ),
  );
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    super.key,
    required this.estimate,
    required this.english,
    required this.onTap,
    this.badge,
  });
  final JourneyEstimate estimate;
  final bool english;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final highlighted = badge != null;
    final card = Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted ? travelBlue : travelBorder,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: highlighted
            ? const [
                BoxShadow(
                  color: Color(0x141769FF),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge case final label?) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
              decoration: BoxDecoration(
                color: travelLime,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: travelBlue,
                ),
              ),
            ),
            const SizedBox(height: Space.md),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${estimate.totalMinutes}',
                style: const TextStyle(
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  travelText(english, 'мин', 'min'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(
                '${journeyClock(estimate.departure)} – ${journeyArrivalLabel(estimate)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          _StepChain(estimate: estimate, english: english),
          const SizedBox(height: Space.md),
          _ProportionBar(estimate: estimate),
          const SizedBox(height: Space.md),
          Text(
            _firstAction(estimate, english),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: Space.xs),
          Text(
            [
              travelText(english, '${estimate.stopCount} буудал', '${estimate.stopCount} stops'),
              _transfersLabel(estimate.transfers, english),
              travelText(english, '${estimate.walkingMeters} м алхана', '${estimate.walkingMeters} m walk'),
            ].join('  ·  '),
            style: const TextStyle(fontSize: 13, color: travelMuted),
          ),
          if (onTap != null) ...[
            const Divider(height: Space.xl, color: travelBorder),
            Row(
              children: [
                Icon(
                  estimate.fare.available
                      ? Icons.payments_outlined
                      : Icons.help_outline_rounded,
                  size: 16,
                  color: travelMuted,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    fareLabel(estimate.fare, english),
                    style: const TextStyle(fontSize: 13, color: travelMuted),
                  ),
                ),
                Text(
                  travelText(english, 'Дэлгэрэнгүй', 'Details'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: travelBlue,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: travelBlue, size: 20),
              ],
            ),
          ],
        ],
      ),
    );
    return onTap == null
        ? card
        : Semantics(
            button: true,
            child: Pressable(onTap: onTap, scale: .98, child: card),
          );
  }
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

  Widget _stat(IconData icon, Color color, String value, String label) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          decoration: BoxDecoration(
            color: travelSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: Space.xs),
              Text(
                value,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: travelMuted),
              ),
            ],
          ),
        ),
      );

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
    var clock = estimate.departure;
    final times = <DateTime>[];
    for (final step in estimate.steps) {
      times.add(clock);
      clock = clock.add(Duration(minutes: step.minutes));
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(_t('Замын дэлгэрэнгүй', 'Route details'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              Space.sm,
              Space.page,
              Space.xl,
            ),
            children: [
              Text(
                '${cityStopName(stops.first.id, english)} → ${cityStopName(stops.last.id, english)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                '${journeyClock(estimate.departure)} – ${journeyArrivalLabel(estimate)}  ·  ${_min(estimate.totalMinutes, english)}  ·  ${_transfersLabel(estimate.transfers, english)}',
                style: const TextStyle(fontSize: 14, color: travelMuted),
              ),
              const SizedBox(height: Space.lg),
              _ProportionBar(estimate: estimate),
              const SizedBox(height: Space.lg),
              Row(
                children: [
                  _stat(Icons.directions_walk_rounded, _walkColor,
                      _min(estimate.walkingMinutes, english), _t('Алхах', 'Walk')),
                  const SizedBox(width: Space.sm),
                  _stat(Icons.hourglass_bottom_rounded, _walkColor,
                      _min(estimate.waitingMinutes, english), _t('Хүлээх', 'Wait')),
                  const SizedBox(width: Space.sm),
                  _stat(Icons.directions_bus_rounded, _rideColor,
                      _min(estimate.ridingMinutes, english), _t('Явах', 'Ride')),
                  if (estimate.transferMinutes > 0) ...[
                    const SizedBox(width: Space.sm),
                    _stat(Icons.transfer_within_a_station_rounded, _transferColor,
                        _min(estimate.transferMinutes, english), _t('Дамжих', 'Transfer')),
                  ],
                ],
              ),
              const SizedBox(height: Space.xl),
              Text(
                _t('Алхам алхмаар', 'Step by step'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Space.lg),
              for (final (i, step) in estimate.steps.indexed)
                _TimelineStep(
                  step: step,
                  english: english,
                  time: times[i],
                  last: false,
                ),
              _TimelineEnd(
                time: estimate.arrival,
                label: cityStopName(stops.last.id, english),
                english: english,
              ),
              if (mapSource.tilesEnabled) ...[
                const SizedBox(height: Space.xl),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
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
                const SizedBox(height: Space.sm),
                Text(
                  _t(
                    'Шугам нь буудлын дарааллыг харуулна, гудамж дагасан зам биш.',
                    'Lines show stop order, not street-by-street directions.',
                  ),
                  style: const TextStyle(fontSize: 12, color: travelMuted),
                ),
              ],
              const SizedBox(height: Space.xl),
              Container(
                padding: const EdgeInsets.all(Space.lg),
                decoration: BoxDecoration(
                  border: Border.all(color: travelBorder),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.payments_outlined, color: travelInk),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fareLabel(estimate.fare, english),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: Space.xs),
                          Text(
                            _t(
                              'Албан ёсны тариф, дамжин суух дүрэм баталгаажаагүй. Аялал эхлүүлэхэд хэтэвчнээс мөнгө хасахгүй.',
                              'Official tariffs and transfer rules are unverified. Starting does not charge your wallet.',
                            ),
                            style: const TextStyle(
                              color: travelMuted,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.md),
              CitySampleNotice(english: english),
              const SizedBox(height: Space.md),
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
                  _t('Цагаар хэр түгжирдэг вэ?', 'How busy by time of day?'),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: travelBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              Space.md,
              Space.page,
              Space.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _min(estimate.totalMinutes, english),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _t(
                          'Очих ${journeyArrivalLabel(estimate)}',
                          'Arrive ${journeyArrivalLabel(estimate)}',
                        ),
                        style: const TextStyle(fontSize: 13, color: travelMuted),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  key: const ValueKey('start-sample-journey'),
                  onPressed: () => onStart(estimate),
                  icon: const Icon(Icons.navigation_rounded),
                  label: Text(_t('Аялал эхлүүлэх', 'Start journey')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One step in a vertical, time-stamped timeline with a coloured rail.
class _TimelineStep extends StatefulWidget {
  const _TimelineStep({
    required this.step,
    required this.english,
    required this.time,
    required this.last,
  });
  final JourneyStep step;
  final bool english;
  final DateTime time;
  final bool last;
  @override
  State<_TimelineStep> createState() => _TimelineStepState();
}

class _TimelineStepState extends State<_TimelineStep> {
  bool _expanded = false;
  String _t(String mn, String en) => travelText(widget.english, mn, en);

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final en = widget.english;
    final color = _stepColor(step.kind);
    final ride = step.kind == JourneyStepKind.ride;
    final title = switch (step.kind) {
      JourneyStepKind.walk => step.toStopId != null
          ? _t(
              '${cityStopName(step.toStopId!, en)} буудал руу алхах',
              'Walk to ${cityStopName(step.toStopId!, en)}',
            )
          : _t('Очих газар руу алхах', 'Walk to your destination'),
      JourneyStepKind.wait => _t(
        '${cityStopName(step.toStopId ?? step.fromStopId ?? '', en)} буудалд хүлээх',
        'Wait at ${cityStopName(step.toStopId ?? step.fromStopId ?? '', en)}',
      ),
      JourneyStepKind.ride => _t(
        '${step.routeCode} автобусанд суух',
        'Ride bus ${step.routeCode}',
      ),
      JourneyStepKind.transfer => _t(
        '${cityStopName(step.toStopId ?? '', en)} буудалд дамжин суух',
        'Transfer at ${cityStopName(step.toStopId ?? '', en)}',
      ),
    };
    final subtitle = switch (step.kind) {
      JourneyStepKind.walk => _t(
        '${step.minutes} мин · ${step.distanceMeters} м',
        '${step.minutes} min · ${step.distanceMeters} m',
      ),
      JourneyStepKind.wait => _t(
        'Ойролцоогоор ${step.minutes} мин',
        'About ${step.minutes} min',
      ),
      JourneyStepKind.ride => _t(
        '${step.minutes} мин · ${step.stopIds.length - 1} буудал · ${cityStopName(step.toStopId ?? '', en)}-д буух',
        '${step.minutes} min · ${step.stopIds.length - 1} stops · exit at ${cityStopName(step.toStopId ?? '', en)}',
      ),
      JourneyStepKind.transfer => _t(
        '${step.minutes} мин',
        '${step.minutes} min',
      ),
    };
    final between = ride && step.stopIds.length > 2
        ? step.stopIds.sublist(1, step.stopIds.length - 1)
        : const <String>[];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                journeyClock(widget.time),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: travelMuted,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: ride ? color : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(
                    _stepIcon(step.kind),
                    size: 14,
                    color: ride ? Colors.white : color,
                  ),
                ),
                Expanded(
                  child: step.kind == JourneyStepKind.walk
                      ? CustomPaint(
                          painter: _DottedRail(color),
                          child: const SizedBox(width: 4),
                        )
                      : Container(
                          width: ride ? 4 : 2,
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          color: color,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: travelMuted),
                  ),
                  if (between.isNotEmpty) ...[
                    const SizedBox(height: Space.xs),
                    InkWell(
                      onTap: () => setState(() => _expanded = !_expanded),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.xs),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _expanded
                                  ? _t('Завсрын буудлуудыг нуух', 'Hide stops')
                                  : _t(
                                      '${between.length} завсрын буудал',
                                      '${between.length} stops in between',
                                    ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: travelBlue,
                              ),
                            ),
                            AnimatedRotation(
                              turns: _expanded ? .5 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: const Icon(
                                Icons.expand_more_rounded,
                                size: 18,
                                color: travelBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _expanded
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final id in between)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Space.xs,
                                    ),
                                    child: Text(
                                      '• ${cityStopName(id, en)}',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                              ],
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DottedRail extends CustomPainter {
  _DottedRail(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 6.0; y < size.height - 2; y += 7) {
      canvas.drawCircle(Offset(size.width / 2, y), 1.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRail old) => old.color != color;
}

class _TimelineEnd extends StatelessWidget {
  const _TimelineEnd({
    required this.time,
    required this.label,
    required this.english,
  });
  final DateTime time;
  final String label;
  final bool english;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 44,
        child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            journeyClock(time),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(
        width: 28,
        child: Icon(Icons.place_rounded, color: travelBlue, size: 24),
      ),
      const SizedBox(width: Space.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            Text(
              travelText(english, 'Очих газар', 'Destination'),
              style: const TextStyle(fontSize: 13, color: travelMuted),
            ),
          ],
        ),
      ),
    ],
  );
}
