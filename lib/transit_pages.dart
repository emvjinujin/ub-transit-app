import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_store.dart';
import 'map_source.dart';
import 'transit_data.dart';

const _purple = Color(0xFFFF385C);
const _muted = Color(0xFF756D80);

class DemoNotice extends StatelessWidget {
  const DemoNotice({
    super.key,
    this.text = 'Жишээ чиглэл • Бодит автобусны GPS холбогдоогүй',
  });
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF0E7FA),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 18, color: _purple),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Color(0xFF604180), fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

class PlannerPage extends StatefulWidget {
  const PlannerPage({
    super.key,
    required this.store,
    this.initialOriginId = 'dragon',
    this.initialDestinationId = 'muis',
  });
  final AppStore store;
  final String initialOriginId;
  final String initialDestinationId;
  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  late String _origin = widget.initialOriginId;
  late String _destination = widget.initialDestinationId;
  List<JourneyPlan>? _plans;
  String? _error;

  void _search() => setState(() {
    _error = _origin == _destination
        ? 'Эхлэх, очих буудал өөр байх ёстой.'
        : null;
    _plans = _error == null ? planJourneys(_origin, _destination) : null;
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      key: const PageStorageKey('planner-scroll'),
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Замчлуулах',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Эхлэх, очих буудлаа сонгоорой.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              _stopField(
                'Хаанаас',
                _origin,
                Icons.trip_origin_rounded,
                (value) => setState(() {
                  _origin = value;
                  _plans = null;
                  _error = null;
                }),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Эхлэх, очих буудлыг солих',
                  onPressed: () => setState(() {
                    final temp = _origin;
                    _origin = _destination;
                    _destination = temp;
                    _plans = null;
                    _error = null;
                  }),
                  icon: const Icon(Icons.swap_vert_rounded, color: _purple),
                ),
              ),
              _stopField(
                'Хаашаа',
                _destination,
                Icons.location_on_outlined,
                (value) => setState(() {
                  _destination = value;
                  _plans = null;
                  _error = null;
                }),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('plan-search'),
                  onPressed: _search,
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Зам тооцоолох'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const DemoNotice(
          text:
              'Д:1–Д:4 нь туршилтын чиглэл. Хугацаа нь жишээ тооцоо; бодит аялалд ашиглахгүй.',
        ),
        const SizedBox(height: 22),
        if (_plans == null && _error == null)
          const _EmptyState(
            icon: Icons.alt_route_rounded,
            title: 'Аяллаа төлөвлөе',
            message:
                'Шууд эсвэл нэг удаа дамжих боломжтой хувилбаруудыг харуулна.',
          ),
        if (_plans != null && _plans!.isEmpty)
          const _EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Чиглэл олдсонгүй',
            message:
                'Эдгээр буудлын хооронд жишээ өгөгдөлд тохирох чиглэл алга. Өөр буудал сонгоорой.',
          ),
        if (_plans != null && _plans!.isNotEmpty) ...[
          Text(
            '${_plans!.length} боломжит хувилбар',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _plans!.length; i++)
            _JourneyCard(plan: _plans![i], first: i == 0, store: widget.store),
        ],
      ],
    ),
  );

  Widget _stopField(
    String label,
    String value,
    IconData icon,
    ValueChanged<String> changed,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _purple),
    ),
    items: [
      for (final stop in demoStops)
        DropdownMenuItem(
          value: stop.id,
          child: Text(stop.name, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (next) {
      if (next != null) changed(next);
    },
  );
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.plan,
    required this.first,
    required this.store,
  });
  final JourneyPlan plan;
  final bool first;
  final AppStore store;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: first ? _purple : const Color(0xFFE6E0EC)),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => JourneyDetailsPage(plan: plan, store: store),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${plan.totalMinutes} минут',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  plan.legs.length == 1 ? 'Шууд' : '1 удаа дамжина',
                  style: const TextStyle(
                    color: _purple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (first) const Chip(label: Text('Хамгийн хурдан')),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < plan.legs.length; i++) ...[
                  if (i > 0)
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: _muted,
                    ),
                  _RouteBadge(plan.legs[i].route.code),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text('${plan.legs.first.from.name} → ${plan.legs.last.to.name}'),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    'Аяллын дэлгэрэнгүй',
                    style: TextStyle(color: _purple),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: _purple),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.store});
  final AppStore store;
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  String _query = '';
  int _filter = 0;
  bool _showMap = true;
  final _searchController = TextEditingController();
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final routes = searchRoutes(_query)
            .where(
              (r) =>
                  _filter != 2 || widget.store.favoriteRouteIds.contains(r.id),
            )
            .toList();
        final stops = demoStops
            .where(
              (s) => s.name.toLowerCase().contains(_query.trim().toLowerCase()),
            )
            .toList();
        return ListView(
          key: const PageStorageKey('explore-scroll'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Автобус, буудал',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _showMap
                        ? 'Газрын зургийг хураах'
                        : 'Газрын зураг харах',
                    onPressed: () => setState(() => _showMap = !_showMap),
                    icon: Icon(
                      _showMap ? Icons.map_rounded : Icons.map_outlined,
                      color: _purple,
                    ),
                  ),
                ],
              ),
            ),
            if (_showMap)
              SizedBox(
                height: 260,
                child: TransitMap(
                  stops: demoStops,
                  onStop: (stop) =>
                      showStopDetails(context, stop, widget.store),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Чиглэл, буудал хайх',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Хайлтыг арилгах',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < 3; i++)
                        ChoiceChip(
                          label: Text(['Чиглэл', 'Буудал', 'Хадгалсан'][i]),
                          selected: _filter == i,
                          onSelected: (_) => setState(() => _filter = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const DemoNotice(),
                  const SizedBox(height: 14),
                  if (_filter == 1) ...[
                    if (stops.isEmpty)
                      const _EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Буудал олдсонгүй',
                        message: 'Өөр нэрээр хайгаарай.',
                      ),
                    for (final stop in stops)
                      Card(
                        color: Colors.white,
                        elevation: 0,
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFF0E7FA),
                            child: Icon(
                              Icons.directions_bus_outlined,
                              color: _purple,
                            ),
                          ),
                          title: Text(stop.name),
                          subtitle: const Text('Жишээ буудал'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () =>
                              showStopDetails(context, stop, widget.store),
                        ),
                      ),
                  ] else ...[
                    if (routes.isEmpty)
                      _EmptyState(
                        icon: Icons.bookmark_border_rounded,
                        title: _filter == 2
                            ? 'Хадгалсан чиглэл алга'
                            : 'Чиглэл олдсонгүй',
                        message: _filter == 2
                            ? 'Чиглэлийн хажуугийн од дээр дарж хадгалаарай.'
                            : 'Өөр нэр эсвэл дугаараар хайгаарай.',
                      ),
                    for (final route in routes)
                      RouteTile(route: route, store: widget.store),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _RouteBadge extends StatelessWidget {
  const _RouteBadge(this.code);
  final String code;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFF0E7FA),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      code,
      style: const TextStyle(color: _purple, fontWeight: FontWeight.w700),
    ),
  );
}

class RouteTile extends StatelessWidget {
  const RouteTile({super.key, required this.route, required this.store});
  final TransitRoute route;
  final AppStore store;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        leading: _RouteBadge(route.code),
        title: Text(route.name),
        subtitle: Text('${route.stopIds.length} буудал • жишээ чиглэл'),
        trailing: IconButton(
          tooltip: store.favoriteRouteIds.contains(route.id)
              ? 'Хадгалснаас хасах'
              : 'Чиглэл хадгалах',
          onPressed: store.isSaving
              ? null
              : () => _toggleFavorite(context, store, route.id),
          icon: Icon(
            store.favoriteRouteIds.contains(route.id)
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            color: _purple,
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => RouteDetailsPage(route: route, store: store),
          ),
        ),
      ),
    ),
  );
}

Future<void> _toggleFavorite(
  BuildContext context,
  AppStore store,
  String id,
) async {
  await store.toggleFavoriteRoute(id);
  if (context.mounted && store.persistenceError != null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(store.persistenceError!)));
  }
}

class RouteDetailsPage extends StatelessWidget {
  const RouteDetailsPage({super.key, required this.route, required this.store});
  final TransitRoute route;
  final AppStore store;
  @override
  Widget build(BuildContext context) {
    final stops = route.stopIds.map((id) => stopById(id)!).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(route.code),
        actions: [
          AnimatedBuilder(
            animation: store,
            builder: (context, _) => IconButton(
              tooltip: store.favoriteRouteIds.contains(route.id)
                  ? 'Хадгалснаас хасах'
                  : 'Чиглэл хадгалах',
              onPressed: store.isSaving
                  ? null
                  : () => _toggleFavorite(context, store, route.id),
              icon: Icon(
                store.favoriteRouteIds.contains(route.id)
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: _purple,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          SizedBox(
            height: 280,
            child: TransitMap(
              stops: stops,
              connectStops: true,
              onStop: (stop) => showStopDetails(context, stop, store),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  route.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const DemoNotice(
                  text:
                      'Буудлуудын дараалал • Шугам нь бодит авто замын маршрут биш.',
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < stops.length; i++)
                  _StopTimeline(
                    stop: stops[i],
                    index: i,
                    last: i == stops.length - 1,
                    onTap: () => showStopDetails(context, stops[i], store),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class JourneyDetailsPage extends StatelessWidget {
  const JourneyDetailsPage({
    super.key,
    required this.plan,
    required this.store,
  });
  final JourneyPlan plan;
  final AppStore store;
  @override
  Widget build(BuildContext context) {
    final ids = <String>[];
    for (final leg in plan.legs) {
      for (final id in leg.stopIds) {
        if (ids.isEmpty || ids.last != id) ids.add(id);
      }
    }
    final stops = ids.map((id) => stopById(id)!).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Аяллын дэлгэрэнгүй')),
      body: ListView(
        children: [
          SizedBox(
            height: 250,
            child: TransitMap(
              stops: stops,
              connectStops: true,
              onStop: (stop) => showStopDetails(context, stop, store),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${plan.totalMinutes} минут • Жишээ тооцоо',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const DemoNotice(
                  text:
                      'Буудлын дараалал, хугацаа нь жишээ. Бодит зорчилтод ашиглахгүй.',
                ),
                const SizedBox(height: 18),
                for (var n = 0; n < plan.legs.length; n++) ...[
                  if (n > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Энд дамжина • ${plan.legs[n].from.name}\nЖишээ хүлээлт: $demoTransferMinutes минут',
                        style: const TextStyle(
                          color: _purple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  _RouteBadge(plan.legs[n].route.code),
                  const SizedBox(height: 8),
                  Text(
                    '${plan.legs[n].minutes} минут • ${plan.legs[n].stopIds.length - 1} буудлын зай',
                  ),
                  for (var i = 0; i < plan.legs[n].stopIds.length; i++)
                    _StopTimeline(
                      stop: stopById(plan.legs[n].stopIds[i])!,
                      index: i,
                      last: i == plan.legs[n].stopIds.length - 1,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StopTimeline extends StatelessWidget {
  const _StopTimeline({
    required this.stop,
    required this.index,
    required this.last,
    this.onTap,
  });
  final TransitStop stop;
  final int index;
  final bool last;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(
      radius: 16,
      backgroundColor: const Color(0xFFF0E7FA),
      child: Text('${index + 1}', style: const TextStyle(color: _purple)),
    ),
    title: Text(stop.name),
    subtitle: index == 0
        ? const Text('Суух буудал')
        : last
        ? const Text('Буух буудал')
        : null,
    onTap: onTap,
  );
}

Future<void> showStopDetails(
  BuildContext context,
  TransitStop stop,
  AppStore store,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: .6,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            stop.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const DemoNotice(text: 'Энэ буудлаар дайрах жишээ чиглэлүүд'),
          const SizedBox(height: 16),
          for (final route in demoRoutes.where(
            (r) => r.stopIds.contains(stop.id),
          ))
            RouteTile(route: route, store: store),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(sheetContext);
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Буудлаас замчлуулах')),
                    body: PlannerPage(
                      store: store,
                      initialOriginId: stop.id,
                      initialDestinationId: stop.id == 'muis'
                          ? 'dragon'
                          : 'muis',
                    ),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.alt_route_rounded),
            label: const Text('Энэ буудлаас явах'),
          ),
        ],
      ),
    ),
  ),
);

class SavedRoutesPage extends StatelessWidget {
  const SavedRoutesPage({super.key, required this.store});
  final AppStore store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Хадгалсан чиглэл')),
    body: AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final saved = demoRoutes
            .where((r) => store.favoriteRouteIds.contains(r.id))
            .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (saved.isEmpty)
              const _EmptyState(
                icon: Icons.star_outline_rounded,
                title: 'Хадгалсан чиглэл алга',
                message: 'Чиглэлийн хажуугийн од дээр дарж хадгалаарай.',
              ),
            for (final route in saved) RouteTile(route: route, store: store),
          ],
        );
      },
    ),
  );
}

class TransitMap extends StatefulWidget {
  const TransitMap({
    super.key,
    required this.stops,
    required this.onStop,
    this.connectStops = false,
    this.accentColor = _purple,
    this.labelText = 'Жишээ буудлууд',
    this.failureText = 'Зураг ачаалсангүй. Буудлын жагсаалт ажиллана.',
    this.retryTooltip = 'Газрын зургийг дахин ачаалах',
    this.mapSource = const OpenStreetMapSource(),
  });
  final List<TransitStop> stops;
  final ValueChanged<TransitStop> onStop;
  final bool connectStops;
  final Color accentColor;
  final String labelText;
  final String failureText;
  final String retryTooltip;
  final MapSource mapSource;
  @override
  State<TransitMap> createState() => _TransitMapState();
}

class _TransitMapState extends State<TransitMap> {
  bool _failed = false;
  int _retry = 0;
  void _tileFailed() {
    if (_failed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_failed) setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.stops.map((s) => LatLng(s.lat, s.lon)).toList();
    return Stack(
      children: [
        FlutterMap(
          key: ValueKey(_retry),
          options: MapOptions(
            initialCenter: const LatLng(47.917, 106.909),
            initialZoom: 12,
            minZoom: 10,
            maxZoom: 18,
            initialCameraFit: points.length > 1
                ? CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints(points),
                    padding: const EdgeInsets.fromLTRB(45, 35, 45, 45),
                  )
                : null,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            if (widget.mapSource.tilesEnabled)
              TileLayer(
                urlTemplate: widget.mapSource.urlTemplate,
                userAgentPackageName: widget.mapSource.userAgent,
                errorTileCallback: (tile, error, stackTrace) => _tileFailed(),
              ),
            if (widget.connectStops)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: points,
                    strokeWidth: 4,
                    color: widget.accentColor,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                for (final stop in widget.stops)
                  Marker(
                    point: LatLng(stop.lat, stop.lon),
                    width: 44,
                    height: 44,
                    child: IconButton.filled(
                      tooltip: stop.name,
                      style: IconButton.styleFrom(
                        backgroundColor: widget.accentColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => widget.onStop(stop),
                      icon: const Icon(Icons.directions_bus_rounded, size: 20),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          left: 8,
          top: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(widget.labelText, style: const TextStyle(fontSize: 12)),
          ),
        ),
        if (_failed)
          Positioned(
            left: 12,
            right: 12,
            bottom: 38,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.failureText,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      tooltip: widget.retryTooltip,
                      onPressed: () => setState(() {
                        _failed = false;
                        _retry++;
                      }),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          right: 0,
          bottom: 0,
          left: 0,
          child: ColoredBox(
            color: Colors.white,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () async {
                var opened = false;
                try {
                  opened = await launchUrl(widget.mapSource.attributionUri);
                } on Exception {
                  opened = false;
                }
                if (context.mounted && !opened) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('OpenStreetMap холбоосыг нээж чадсангүй.'),
                    ),
                  );
                }
              },
              child: Text(
                widget.mapSource.attribution,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        Icon(icon, size: 38, color: _purple),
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
          style: const TextStyle(color: _muted),
        ),
      ],
    ),
  );
}
