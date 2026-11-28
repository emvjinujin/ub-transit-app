import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'discovery_data.dart';
import 'map_source.dart';
import 'transit_data.dart';
import 'travel_store.dart';
import 'travel_ui.dart';

const _ubCenter = LatLng(47.9188, 106.9176);

/// Map and search share one small, offline directory. The map is a basemap,
/// never a claim that the sample transit service or live location is connected.
class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({
    super.key,
    required this.store,
    required this.onMenu,
    required this.onCityDirections,
    required this.onIntercity,
    required this.onAllJourneys,
    this.mapSource = const OpenStreetMapSource(),
  });

  final TravelStore store;
  final VoidCallback onMenu;
  final void Function(String fromStopId, String toStopId) onCityDirections;
  final void Function(String destinationId) onIntercity;
  final VoidCallback onAllJourneys;
  final MapSource mapSource;

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  final _query = TextEditingController();
  final _map = MapController();
  DiscoveryCategory _category = DiscoveryCategory.all;
  bool _visitorPicks = false;
  bool _showMap = true;
  bool _mapReady = false;
  bool _tileFailed = false;
  int _mapAttempt = 0;
  String? _selectedId;

  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);

  List<DiscoveryPlace> get _visible => discoveryPlaces
      .where((place) {
        return (_category == DiscoveryCategory.all ||
                place.category == _category) &&
            (!_visitorPicks || place.visitorPick) &&
            place.matches(_query.text);
      })
      .toList(growable: false);

  @override
  void dispose() {
    _query.dispose();
    _map.dispose();
    super.dispose();
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    _query.clear();
    setState(() {
      _category = DiscoveryCategory.all;
      _visitorPicks = false;
      _showMap = true;
      _selectedId = null;
    });
    _recenter();
  }

  void _recenter() {
    if (!_mapReady) return;
    try {
      final points = discoveryPlaces
          .where((p) => p.lat != null && p.lon != null)
          .map((p) => LatLng(p.lat!, p.lon!))
          .toList();
      _map.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.fromLTRB(42, 54, 42, 38),
        ),
      );
    } on StateError {
      // The map can be unmounted while a compact/keyboard layout shows a list.
    }
  }

  void _zoom(double delta) {
    if (!_mapReady) return;
    final camera = _map.camera;
    _map.move(
      camera.center,
      (camera.zoom + delta).clamp(10.0, 18.0).toDouble(),
    );
  }

  Future<void> _open(DiscoveryPlace place) async {
    FocusScope.of(context).unfocus();
    if (place.travelPlaceId != null) {
      widget.onIntercity(place.travelPlaceId!);
      return;
    }
    setState(() => _selectedId = place.id);
    if (_mapReady && place.lat != null && place.lon != null) {
      try {
        _map.move(LatLng(place.lat!, place.lon!), 14);
      } on StateError {
        // The directory remains usable when the map is not mounted.
      }
    }
    await showDiscoveryPlaceDetails(
      context,
      place: place,
      store: widget.store,
      onCityDirections: widget.onCityDirections,
      onIntercity: widget.onIntercity,
    );
  }

  void _onTileError() {
    if (_tileFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tileFailed) setState(() => _tileFailed = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) => SafeArea(
      bottom: false,
      child: Column(
        children: [
          _header(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final places = _visible;
                final local = places
                    .where((p) => p.lat != null && p.lon != null)
                    .toList();
                final canShowMap =
                    widget.mapSource.tilesEnabled &&
                    _showMap &&
                    local.isNotEmpty &&
                    constraints.maxHeight >= 330 &&
                    MediaQuery.viewInsetsOf(context).bottom == 0;
                return canShowMap ? _mapView(places, local) : _listView(places);
              },
            ),
          ),
        ],
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    child: Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: travelInk,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 8, 7),
            child: Row(
              children: [
                IconButton(
                  tooltip: _t('Цэс', 'Menu'),
                  onPressed: widget.onMenu,
                  style: IconButton.styleFrom(foregroundColor: Colors.white),
                  icon: const Icon(Icons.menu_rounded),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'UB Smart Transit',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.6,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _t('Улаанбаатарын тээвэр', 'Ulaanbaatar transit'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFCCD9ED),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.store.isSaving
                      ? null
                      : () async {
                          final saved = await widget.store.setEnglish(
                            !_english,
                          );
                          if (mounted && !saved) {
                            _showStoreError(context, widget.store);
                          }
                        },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: const Color(0xFFCCD9ED),
                    backgroundColor: const Color(0xFF2B3952),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    _english ? 'MN' : 'EN',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _query,
          onChanged: (_) => setState(() => _selectedId = null),
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 14, color: travelInk),
          decoration: InputDecoration(
            hintText: _t('Хаашаа очих вэ?', 'Where would you like to go?'),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: travelInk,
              size: 23,
            ),
            suffixIcon: _query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: _t('Хайлт цэвэрлэх', 'Clear search'),
                    onPressed: () {
                      _query.clear();
                      setState(() => _selectedId = null);
                    },
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: travelBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: travelBorder),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _FilterPill(
                label: _t('Жуулчны сонголт', 'Visitor picks'),
                icon: Icons.auto_awesome_outlined,
                selected: _visitorPicks,
                onTap: () => setState(() {
                  _visitorPicks = !_visitorPicks;
                  _selectedId = null;
                }),
                accent: true,
              ),
              for (final category in DiscoveryCategory.values)
                _FilterPill(
                  label: discoveryCategoryName(category, _english),
                  icon: _categoryIcon(category),
                  selected: _category == category,
                  onTap: () => setState(() {
                    _category = category;
                    _selectedId = null;
                    if (category == DiscoveryCategory.intercity) {
                      _visitorPicks = false;
                    }
                  }),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _mapView(List<DiscoveryPlace> places, List<DiscoveryPlace> local) {
    final selected =
        local.where((place) => place.id == _selectedId).firstOrNull ??
        local.first;
    final points = local.map((p) => LatLng(p.lat!, p.lon!)).toList();
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                key: ValueKey(_mapAttempt),
                mapController: _map,
                options: MapOptions(
                  initialCenter: _ubCenter,
                  initialZoom: 12,
                  minZoom: 10,
                  maxZoom: 18,
                  initialCameraFit: points.length > 1
                      ? CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints(points),
                          padding: const EdgeInsets.fromLTRB(42, 58, 42, 40),
                        )
                      : null,
                  onMapReady: () => _mapReady = true,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: widget.mapSource.urlTemplate,
                    userAgentPackageName: widget.mapSource.userAgent,
                    errorTileCallback: (_, error, stackTrace) => _onTileError(),
                  ),
                  MarkerLayer(
                    markers: [
                      for (final place in local)
                        Marker(
                          point: LatLng(place.lat!, place.lon!),
                          width: 52,
                          height: 52,
                          child: Semantics(
                            button: true,
                            label: place.name(_english),
                            selected: _selectedId == place.id,
                            child: Tooltip(
                              message: place.name(_english),
                              child: Material(
                                color: _selectedId == place.id
                                    ? travelLime
                                    : travelBlue,
                                elevation: 3,
                                shadowColor: travelInk.withValues(alpha: .2),
                                shape: const CircleBorder(
                                  side: BorderSide(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _open(place),
                                  child: Icon(
                                    _categoryIcon(place.category),
                                    size: 23,
                                    color: _selectedId == place.id
                                        ? travelInk
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  RichAttributionWidget(
                    showFlutterMapAttribution: false,
                    alignment: AttributionAlignment.bottomLeft,
                    popupBackgroundColor: Colors.white,
                    permanentHeight: 28,
                    attributions: [
                      LogoSourceAttribution(
                        ColoredBox(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Text(
                              widget.mapSource.attribution,
                              style: const TextStyle(
                                fontSize: 10,
                                color: travelInk,
                              ),
                            ),
                          ),
                        ),
                        height: 28,
                        tooltip: widget.mapSource.attribution,
                        onTap: () => _openAttribution(
                          context,
                          _english,
                          uri: widget.mapSource.attributionUri,
                        ),
                      ),
                      TextSourceAttribution(
                        widget.mapSource.attribution,
                        onTap: () => _openAttribution(
                          context,
                          _english,
                          uri: widget.mapSource.attributionUri,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                left: 14,
                top: 14,
                right: 72,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .96),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: travelBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: travelInk,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            _t(
                              '${local.length} газар',
                              '${local.length} places',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Column(
                  children: [
                    _SquareControl(
                      icon: Icons.add_rounded,
                      tooltip: _t('Ойртуулах', 'Zoom in'),
                      onPressed: () => _zoom(1),
                    ),
                    const SizedBox(height: 6),
                    _SquareControl(
                      icon: Icons.remove_rounded,
                      tooltip: _t('Холдуулах', 'Zoom out'),
                      onPressed: () => _zoom(-1),
                    ),
                    const SizedBox(height: 12),
                    _SquareControl(
                      icon: Icons.center_focus_strong_rounded,
                      tooltip: _t(
                        'Улаанбаатарын газруудыг төвлөрүүлэх',
                        'Center Ulaanbaatar places',
                      ),
                      onPressed: _recenter,
                    ),
                  ],
                ),
              ),
              if (_tileFailed)
                Positioned(
                  left: 12,
                  right: 70,
                  bottom: 42,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _t(
                                'Зарим зураг ачаалсангүй. Жагсаалтаар хайж болно.',
                                'Some tiles did not load. Search the place list instead.',
                              ),
                              style: const TextStyle(fontSize: 11, height: 1.4),
                            ),
                          ),
                          IconButton(
                            tooltip: _t('Дахин ачаалах', 'Retry map'),
                            onPressed: () => setState(() {
                              _mapReady = false;
                              _tileFailed = false;
                              _mapAttempt++;
                            }),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        _mapPreview(selected, places.length),
      ],
    );
  }

  Widget _mapPreview(DiscoveryPlace place, int count) => Container(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
    decoration: const BoxDecoration(
      color: travelCream,
      border: Border(top: BorderSide(color: travelBorder)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _visitorPicks
                    ? _t('УБ-тай танилцъя', 'A first look at UB')
                    : _t('Хайж, нээж, аялаарай', 'Find your next place'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _showMap = false;
                _mapReady = false;
              }),
              icon: const Icon(Icons.list_rounded, size: 18),
              label: Text(
                _t('Жагсаалт ($count)', 'List ($count)'),
                style: const TextStyle(fontSize: 11),
              ),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
        _PlaceCard(
          place: place,
          store: widget.store,
          onOpen: () => _open(place),
          compact: true,
        ),
        const SizedBox(height: 8),
        Text(
          _t(
            'Байршил ойролцоо · Жишээ чиглэлүүд',
            'Approximate places · Sample transit routes',
          ),
          style: const TextStyle(fontSize: 10, color: travelMuted),
        ),
      ],
    ),
  );

  Widget _listView(List<DiscoveryPlace> places) => ListView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              _query.text.trim().isNotEmpty
                  ? _t('Хайлтын үр дүн', 'Search results')
                  : _visitorPicks
                  ? _t('УБ-тай танилцъя', 'A first look at UB')
                  : _t('Газруудыг нээх', 'Explore places'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -.6,
              ),
            ),
          ),
          IconButton(
            tooltip: _t('Газрын зураг харах', 'Show map'),
            onPressed: () {
              FocusScope.of(context).unfocus();
              setState(() {
                _showMap = true;
                _mapReady = false;
              });
            },
            icon: const Icon(Icons.map_outlined, color: travelInk),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: travelBorder),
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        _t(
          '${places.length} газар · Кирилл эсвэл латинаар хайна',
          '${places.length} places · Search in Mongolian or English',
        ),
        style: const TextStyle(fontSize: 11, color: travelMuted, height: 1.5),
      ),
      const SizedBox(height: 16),
      if (places.isEmpty)
        _DiscoveryEmpty(
          title: _t('Тохирох газар олдсонгүй', 'No matching places'),
          message: _t(
            'Жагсаалтад буй газрын нэрээр хайх эсвэл шүүлтүүрээ цэвэрлээрэй.',
            'Try a name from this directory or clear your filters.',
          ),
          actionLabel: _t('Шүүлтүүр цэвэрлэх', 'Reset filters'),
          onAction: _reset,
        ),
      for (final place in places)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _PlaceCard(
            place: place,
            store: widget.store,
            onOpen: () => _open(place),
          ),
        ),
      const SizedBox(height: 6),
      _DirectoryNotice(english: _english),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: widget.onAllJourneys,
        icon: const Icon(Icons.route_rounded, size: 19),
        label: Text(
          _t('Хот хоорондын аялал харьцуулах', 'Compare intercity journeys'),
        ),
      ),
    ],
  );
}

/// This sheet closes before asking the shell to navigate to a route.
Future<void> showDiscoveryPlaceDetails(
  BuildContext context, {
  required DiscoveryPlace place,
  required TravelStore store,
  required void Function(String fromStopId, String toStopId) onCityDirections,
  required void Function(String destinationId) onIntercity,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: travelCream,
    builder: (context) => _PlaceDetailsSheet(
      place: place,
      store: store,
      onCityDirections: onCityDirections,
      onIntercity: onIntercity,
    ),
  );
}

class _PlaceDetailsSheet extends StatefulWidget {
  const _PlaceDetailsSheet({
    required this.place,
    required this.store,
    required this.onCityDirections,
    required this.onIntercity,
  });
  final DiscoveryPlace place;
  final TravelStore store;
  final void Function(String, String) onCityDirections;
  final void Function(String) onIntercity;
  @override
  State<_PlaceDetailsSheet> createState() => _PlaceDetailsSheetState();
}

class _PlaceDetailsSheetState extends State<_PlaceDetailsSheet> {
  late String _fromId = widget.place.stopId == 'sukhbaatar'
      ? 'dragon'
      : 'sukhbaatar';
  late String _toId = widget.place.stopId ?? 'sukhbaatar';
  bool get _english => widget.store.english;
  String _t(String mn, String en) => travelText(_english, mn, en);
  List<DiscoveryPlace> get _cityPlaces =>
      discoveryPlaces.where((p) => p.stopId != null).toList();

  void _usePlaceAs(bool origin) {
    final id = widget.place.stopId;
    if (id == null) return;
    setState(() {
      if (origin) {
        _fromId = id;
        if (_toId == id) {
          _toId = _cityPlaces.firstWhere((p) => p.stopId != id).stopId!;
        }
      } else {
        _toId = id;
        if (_fromId == id) {
          _fromId = _cityPlaces.firstWhere((p) => p.stopId != id).stopId!;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          22 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.place.stopId case final stopId?) ...[
                _stopHeader(context),
                const SizedBox(height: 14),
                _stopRouteBoard(stopId),
                const SizedBox(height: 14),
                _stopJourney(context, stopId),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: travelLime,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        _categoryIcon(widget.place.category),
                        color: travelInk,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            discoveryCategoryName(
                              widget.place.category,
                              _english,
                            ).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                              color: travelMuted,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.place.name(_english),
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.6,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: _t('Хаах', 'Close'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  widget.place.description(_english),
                  style: const TextStyle(
                    fontSize: 13,
                    color: travelMuted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 14),
                _SavePlaceButton(
                  place: widget.place,
                  store: widget.store,
                  expanded: true,
                ),
                const SizedBox(height: 20),
                if (widget.place.travelPlaceId != null) ...[
                  Text(
                    _t(
                      'Улаанбаатараас аялах жишээ сонголтуудыг харьцуулна.',
                      'Compare sample journeys departing from Ulaanbaatar.',
                    ),
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onIntercity(widget.place.travelPlaceId!);
                      },
                      icon: const Icon(Icons.route_rounded, size: 20),
                      label: Text(
                        _t(
                          'Тээврийн сонголт харах',
                          'Compare transport options',
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _DirectoryNotice(english: _english),
              ],
              if (widget.place.lat != null && widget.place.lon != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${_t('Ойролцоо координат', 'Approximate coordinates')}: ${widget.place.lat!.toStringAsFixed(4)}, ${widget.place.lon!.toStringAsFixed(4)}',
                    style: const TextStyle(fontSize: 11, color: travelMuted),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _stopHeader(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [travelInk, Color(0xFF23457A)],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF314B72),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.directions_bus_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            const Spacer(),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: travelCream,
                shape: BoxShape.circle,
              ),
              child: _SavePlaceButton(place: widget.place, store: widget.store),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: _t('Хаах', 'Close'),
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF314B72),
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _t('Жишээ автобусны буудал', 'Sample bus stop'),
          style: const TextStyle(
            color: Color(0xFFB9D8FF),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Semantics(
          header: true,
          child: Text(
            widget.place.name(_english),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.place.description(_english),
          style: const TextStyle(
            color: Color(0xFFE0ECFC),
            fontSize: 13,
            height: 1.45,
          ),
        ),
      ],
    ),
  );

  Widget _stopRouteBoard(String stopId) {
    final routes = demoRoutes
        .where((route) => route.stopIds.contains(stopId))
        .toList(growable: false);
    return _stopSection(
      title: _t('Буудлаар дайрах чиглэлүүд', 'Routes at this stop'),
      children: [
        if (routes.isEmpty)
          Text(
            _t(
              'Энэ буудалд жишээ чиглэл алга.',
              'No sample routes at this stop.',
            ),
            style: const TextStyle(color: travelMuted, fontSize: 13),
          ),
        for (var index = 0; index < routes.length; index++) ...[
          if (index > 0) const Divider(height: 1, color: travelBorder),
          _stopRouteRow(routes[index], stopId),
        ],
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: travelMuted,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _t(
                  'Жишээ чиглэлүүд. Хуваарь, бодит ирэх цаг холбогдоогүй.',
                  'Sample routes. Timetables and live arrivals are unavailable.',
                ),
                style: const TextStyle(
                  color: travelMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stopRouteRow(TransitRoute route, String stopId) {
    final lastStopId = route.stopIds.last;
    final atTerminus = stopId == lastStopId;
    final destination =
        discoveryPlaceById(lastStopId)?.name(_english) ??
        stopById(lastStopId)?.name ??
        route.name;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: travelLime,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Text(
                route.code,
                style: const TextStyle(
                  color: travelInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              atTerminus ? _t('Эцсийн буудал', 'Last stop') : destination,
              style: const TextStyle(
                color: travelInk,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Icon(
            atTerminus ? Icons.flag_outlined : Icons.arrow_forward_rounded,
            color: travelMuted,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _stopJourney(BuildContext context, String stopId) => _stopSection(
    title: _t('Аяллаа төлөвлөх', 'Plan your journey'),
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ChoiceChip(
            key: const ValueKey('discovery-stop-from'),
            avatar: const Icon(Icons.trip_origin_rounded, size: 17),
            label: Text(_t('Эндээс', 'From here')),
            selected: _fromId == stopId,
            selectedColor: travelLime,
            showCheckmark: false,
            onSelected: (_) => _usePlaceAs(true),
          ),
          ChoiceChip(
            key: const ValueKey('discovery-stop-to'),
            avatar: const Icon(Icons.location_on_outlined, size: 17),
            label: Text(_t('Энд очих', 'To here')),
            selected: _toId == stopId,
            selectedColor: travelLime,
            showCheckmark: false,
            onSelected: (_) => _usePlaceAs(false),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _stopField(_t('Хаанаас', 'From'), _fromId, true),
      const SizedBox(height: 12),
      _stopField(_t('Хаашаа', 'To'), _toId, false),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: _fromId == _toId
            ? null
            : () {
                final from = _fromId;
                final to = _toId;
                Navigator.pop(context);
                widget.onCityDirections(from, to);
              },
        icon: const Icon(Icons.alt_route_rounded, size: 20),
        label: Text(
          _t('Жишээ замуудыг харьцуулах', 'Compare sample routes'),
          textAlign: TextAlign.center,
        ),
      ),
      if (_fromId == _toId)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _t(
              'Эхлэх болон очих газраа ялгаатай сонгоно уу.',
              'Choose a different origin and destination.',
            ),
            style: const TextStyle(color: travelMuted, fontSize: 12),
          ),
        ),
    ],
  );

  Widget _stopSection({
    required String title,
    required List<Widget> children,
  }) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: travelBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: travelInk,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );

  Widget _stopField(String label, String id, bool origin) =>
      DropdownButtonFormField<String>(
        key: ValueKey('$origin-$id-$_english'),
        initialValue: id,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            origin ? Icons.trip_origin_rounded : Icons.location_on_outlined,
            color: origin ? travelBlue : travelInk,
          ),
        ),
        items: [
          for (final place in _cityPlaces)
            DropdownMenuItem(
              value: place.stopId!,
              child: Text(
                place.name(_english),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() {
              if (origin) {
                _fromId = value;
              } else {
                _toId = value;
              }
            });
          }
        },
      );
}

class SavedPlacesPage extends StatelessWidget {
  const SavedPlacesPage({
    super.key,
    required this.store,
    required this.onOpen,
    required this.onExplore,
  });
  final TravelStore store;
  final void Function(DiscoveryPlace) onOpen;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final english = store.english;
      final places = discoveryPlaces
          .where((place) => store.savedPlaceIds.contains(place.id))
          .toList();
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text(
              travelText(
                english,
                'Дахиад очих газрууд',
                'Places for another day',
              ),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -.7,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              travelText(
                english,
                'Энэ төхөөрөмж дээр хадгалсан ${places.length} газар.',
                '${places.length} places saved on this device.',
              ),
              style: const TextStyle(
                fontSize: 12,
                color: travelMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            if (places.isEmpty)
              _DiscoveryEmpty(
                title: travelText(
                  english,
                  'Таны жижигхэн аяллын жагсаалт',
                  'Your own little travel list',
                ),
                message: travelText(
                  english,
                  'Газрын хавчуургыг дарж хадгалаад, дараа нь эндээс замаа сонгоорой.',
                  'Bookmark a place, then come back here to plan how to get there.',
                ),
                actionLabel: travelText(
                  english,
                  'Газруудыг нээх',
                  'Explore places',
                ),
                onAction: onExplore,
              ),
            for (final place in places)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PlaceCard(
                  place: place,
                  store: store,
                  onOpen: () => onOpen(place),
                ),
              ),
            if (store.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  store.error!,
                  style: const TextStyle(
                    color: travelMuted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            _DirectoryNotice(english: english),
          ],
        ),
      );
    },
  );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.place,
    required this.store,
    required this.onOpen,
    this.compact = false,
  });
  final DiscoveryPlace place;
  final TravelStore store;
  final VoidCallback onOpen;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final english = store.english;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: const BorderSide(color: travelBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            13,
            compact ? 10 : 14,
            4,
            compact ? 10 : 14,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 48,
                decoration: BoxDecoration(
                  color: place.travelPlaceId != null
                      ? const Color(0xFFE8F0FF)
                      : const Color(0xFFF0F4FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _categoryIcon(place.category),
                  size: 23,
                  color: travelInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.name(english),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 13 : 15,
                        height: 1.3,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      compact
                          ? discoveryCategoryName(place.category, english)
                          : place.description(english),
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: travelMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              _SavePlaceButton(place: place, store: store),
              if (!compact)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: travelMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavePlaceButton extends StatelessWidget {
  const _SavePlaceButton({
    required this.place,
    required this.store,
    this.expanded = false,
  });
  final DiscoveryPlace place;
  final TravelStore store;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final saved = store.savedPlaceIds.contains(place.id);
    final label = travelText(
      store.english,
      saved ? 'Хадгалсан газраас хасах' : 'Газрыг хадгалах',
      saved ? 'Remove saved place' : 'Save place',
    );
    Future<void> toggle() async {
      final success = await store.toggleSavedPlace(place.id);
      if (context.mounted && !success) _showStoreError(context, store);
    }

    if (expanded) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: store.isSaving ? null : toggle,
          icon: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            size: 19,
          ),
          label: Text(
            travelText(
              store.english,
              saved ? 'Хадгалсан · Хасах' : 'Дараа очихоор хадгалах',
              saved ? 'Saved · Remove' : 'Save for another day',
            ),
          ),
        ),
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: store.isSaving ? null : toggle,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: saved ? travelInk : travelMuted,
        size: 22,
      ),
    );
  }
}

class _SquareControl extends StatelessWidget {
  const _SquareControl({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15),
      side: const BorderSide(color: travelBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: Icon(icon, color: travelInk, size: 22),
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? (accent ? travelLime : travelInk) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: selected ? (accent ? travelLime : travelInk) : travelBorder,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected && !accent ? Colors.white : travelInk,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected && !accent ? Colors.white : travelInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DirectoryNotice extends StatelessWidget {
  const _DirectoryNotice({required this.english});
  final bool english;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFE8F0FF),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 16, color: travelInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            travelText(
              english,
              'Газрын лавлах, ойролцоо байрлал. Хотын зам, хугацаа нь жишээ; бодит GPS болон автобус ирэх цаг холбогдоогүй.',
              'A small directory with approximate places. City routes and times are examples; live GPS and bus arrivals are not connected.',
            ),
            style: const TextStyle(fontSize: 11, height: 1.5, color: travelInk),
          ),
        ),
      ],
    ),
  );
}

class _DiscoveryEmpty extends StatelessWidget {
  const _DiscoveryEmpty({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 26),
    child: Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: const BoxDecoration(
            color: travelLime,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.travel_explore_rounded,
            size: 32,
            color: travelInk,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            height: 1.25,
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: travelMuted, fontSize: 13, height: 1.6),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    ),
  );
}

IconData _categoryIcon(DiscoveryCategory category) => switch (category) {
  DiscoveryCategory.all => Icons.explore_outlined,
  DiscoveryCategory.sights => Icons.account_balance_outlined,
  DiscoveryCategory.shopping => Icons.storefront_outlined,
  DiscoveryCategory.stops => Icons.directions_bus_outlined,
  DiscoveryCategory.intercity => Icons.landscape_outlined,
};

void _showStoreError(BuildContext context, TravelStore store) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        store.error ??
            travelText(
              store.english,
              'Өөрчлөлтийг хадгалж чадсангүй.',
              'Your change could not be saved.',
            ),
      ),
    ),
  );
}

Future<void> _openAttribution(
  BuildContext context,
  bool english, {
  Uri? uri,
}) async {
  var opened = false;
  try {
    opened = await launchUrl(
      uri ?? Uri.parse('https://www.openstreetmap.org/copyright'),
    );
  } on Exception {
    opened = false;
  }
  if (context.mounted && !opened) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          travelText(
            english,
            'OpenStreetMap холбоосыг нээж чадсангүй.',
            'Could not open the OpenStreetMap attribution.',
          ),
        ),
      ),
    );
  }
}
