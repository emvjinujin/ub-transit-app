import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'discovery_data.dart';
import 'map_source.dart';
import 'transit_data.dart';
import 'travel_motion.dart';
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

  Widget _header() => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 4)),
      ],
    ),
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
    child: Column(
      children: [
        Row(
          children: [
            const Icon(Icons.directions_bus_rounded, color: travelRose, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'UB Smart Transit',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.5,
                      color: travelRose,
                    ),
                  ),
                  Text(
                    _t('Улаанбаатарын тээвэр', 'Ulaanbaatar transit'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: travelMuted),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: widget.store.isSaving
                  ? null
                  : () async {
                      final saved = await widget.store.setEnglish(!_english);
                      if (mounted && !saved) {
                        _showStoreError(context, widget.store);
                      }
                    },
              icon: const Icon(Icons.language_rounded, size: 18),
              label: Text(
                _english ? 'MN' : 'EN',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              style: TextButton.styleFrom(
                foregroundColor: travelInk,
                minimumSize: const Size(44, 40),
                shape: const StadiumBorder(),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: travelBorder),
              ),
              child: IconButton(
                tooltip: _t('Цэс', 'Menu'),
                onPressed: widget.onMenu,
                icon: const Icon(Icons.menu_rounded, size: 20, color: travelInk),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 4)),
              BoxShadow(color: Color(0x0A000000), blurRadius: 1, offset: Offset(0, 0)),
            ],
          ),
          child: TextField(
            controller: _query,
            onChanged: (_) => setState(() => _selectedId = null),
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 14, color: travelInk, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: _t('Хаашаа очих вэ?', 'Where would you like to go?'),
              hintStyle: const TextStyle(fontSize: 14, color: travelInk, fontWeight: FontWeight.w600),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.search_rounded, color: travelInk, size: 24),
              ),
              suffixIcon: _query.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: _t('Хайлт цэвэрлэх', 'Clear search'),
                      onPressed: () {
                        _query.clear();
                        setState(() => _selectedId = null);
                      },
                      icon: const Icon(Icons.cancel_rounded, size: 20, color: travelMuted),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 17, horizontal: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: const BorderSide(color: Color(0xFFEBEBEB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: const BorderSide(color: Color(0xFFEBEBEB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: const BorderSide(color: travelInk, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 74,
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
                                    ? travelInk
                                    : Colors.white,
                                elevation: 4,
                                shadowColor: travelInk.withValues(alpha: .2),
                                shape: const CircleBorder(
                                  side: BorderSide(
                                    color: Color(0x1A000000),
                                    width: 1,
                                  ),
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _open(place),
                                  child: Icon(
                                    _categoryIcon(place.category),
                                    size: 23,
                                    color: _selectedId == place.id
                                        ? Colors.white
                                        : travelInk,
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: travelCardShadow,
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
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [
        BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, -4)),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFDDDDDD),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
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
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, .15),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: _PlaceCard(
            key: ValueKey(place.id),
            place: place,
            store: widget.store,
            onOpen: () => _open(place),
            compact: true,
          ),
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
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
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
            icon: const Icon(Icons.map_rounded, color: Colors.white, size: 20),
            style: IconButton.styleFrom(backgroundColor: travelInk),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        _t(
          '${places.length} газар · Кирилл эсвэл латинаар хайна',
          '${places.length} places · Search in Mongolian or English',
        ),
        style: const TextStyle(fontSize: 13, color: travelMuted, height: 1.5),
      ),
      const SizedBox(height: 18),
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
      for (final (i, place) in places.indexed)
        FadeInUp(
          key: ValueKey('place-${place.id}'),
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 26),
            child: _PlaceCard(
              place: place,
              store: widget.store,
              onOpen: () => _open(place),
            ),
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
    sheetAnimationStyle: travelSheetAnimation,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: _PlacePhoto(place: widget.place, iconSize: 56),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  fontSize: 15,
                  color: travelInk,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              _SavePlaceButton(
                place: widget.place,
                store: widget.store,
                expanded: true,
              ),
              const SizedBox(height: 20),
              if (widget.place.stopId != null) ...[
                Text(
                  '${_t('Жишээ буудлын ID', 'Sample stop ID')}: ${widget.place.stopId}',
                  style: const TextStyle(fontSize: 12, color: travelMuted),
                ),
                const SizedBox(height: 10),
                for (final route in demoRoutes.where(
                  (route) => route.stopIds.contains(widget.place.stopId),
                ))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${route.code} → ${discoveryPlaceById(route.stopIds.last)?.name(_english) ?? route.stopIds.last} · ${_t('Жишээ', 'Sample')}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Text(
                  _t(
                    'Хуваарь: байхгүй · Бодит ирэх цаг: холбогдоогүй\nҮйлчилгээний мэдэгдэл, хүртээмж: баталгаажаагүй',
                    'Timetable: unavailable · Live arrivals: not connected\nService alerts and accessibility: unverified',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: travelMuted,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _usePlaceAs(true),
                        icon: const Icon(Icons.trip_origin_rounded, size: 17),
                        label: Text(_t('Эндээс', 'From here')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _usePlaceAs(false),
                        icon: const Icon(Icons.location_on_outlined, size: 17),
                        label: Text(_t('Энд очих', 'To here')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _stopField(_t('Хаанаас', 'From'), _fromId, true),
                const SizedBox(height: 12),
                _stopField(_t('Хаашаа', 'To'), _toId, false),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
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
                    ),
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
              ] else if (widget.place.travelPlaceId != null) ...[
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
                      _t('Тээврийн сонголт харах', 'Compare transport options'),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _DirectoryNotice(english: _english),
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

  Widget _stopField(String label, String id, bool origin) =>
      DropdownButtonFormField<String>(
        key: ValueKey('$origin-$id-$_english'),
        initialValue: id,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            origin ? Icons.trip_origin_rounded : Icons.location_on_outlined,
            color: travelInk,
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
                padding: const EdgeInsets.only(bottom: 26),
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
    super.key,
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
    if (compact) {
      return Pressable(
        onTap: onOpen,
        scale: .98,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _PlacePhoto(place: place, iconSize: 28),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.name(english),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      discoveryCategoryName(place.category, english),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: travelMuted),
                    ),
                  ],
                ),
              ),
              _SavePlaceButton(place: place, store: store),
            ],
          ),
        ),
      );
    }
    return Pressable(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.75,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Positioned.fill(child: _PlacePhoto(place: place, iconSize: 52)),
                  if (place.visitorPick)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: TravelBadge(
                        label: travelText(english, 'Жуулчны сонголт', 'Visitor pick'),
                      ),
                    ),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: _SavePlaceButton(place: place, store: store, overlay: true),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            place.name(english),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            place.description(english),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.4, color: travelMuted),
          ),
          const SizedBox(height: 3),
          Text(
            discoveryCategoryName(place.category, english),
            style: const TextStyle(fontSize: 14, color: travelMuted),
          ),
        ],
      ),
    );
  }
}

/// A code-drawn "photo" for a place: intercity places use the painted
/// landscapes; city places get a soft category gradient with a large icon.
class _PlacePhoto extends StatelessWidget {
  const _PlacePhoto({required this.place, required this.iconSize});
  final DiscoveryPlace place;
  final double iconSize;
  @override
  Widget build(BuildContext context) {
    final travelId = place.travelPlaceId;
    if (travelId != null) {
      return SteppeLandscape(variant: travelPlaceVariant(travelId));
    }
    final colors = switch (place.category) {
      DiscoveryCategory.sights => const [Color(0xFFFFD3C4), Color(0xFFF7A08C)],
      DiscoveryCategory.shopping => const [Color(0xFFFFE6B8), Color(0xFFF5B85C)],
      DiscoveryCategory.stops => const [Color(0xFFD5E4FF), Color(0xFF8DB1EE)],
      DiscoveryCategory.intercity => const [Color(0xFFCDE6D4), Color(0xFF7DB592)],
      DiscoveryCategory.all => const [Color(0xFFEDEDED), Color(0xFFCFCFCF)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -iconSize * .3,
            bottom: -iconSize * .3,
            child: Icon(
              _categoryIcon(place.category),
              size: iconSize * 2.4,
              color: Colors.white.withValues(alpha: .22),
            ),
          ),
          Center(
            child: Icon(
              _categoryIcon(place.category),
              size: iconSize,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavePlaceButton extends StatelessWidget {
  const _SavePlaceButton({
    required this.place,
    required this.store,
    this.expanded = false,
    this.overlay = false,
  });
  final DiscoveryPlace place;
  final TravelStore store;
  final bool expanded;
  final bool overlay;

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
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 19,
            color: saved ? travelRose : travelInk,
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
    if (overlay) {
      return IconButton(
        tooltip: label,
        onPressed: store.isSaving ? null : toggle,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: AnimatedHeart(saved: saved),
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: store.isSaving ? null : toggle,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: AnimatedHeart(saved: saved, size: 22, overlay: false),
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
    shape: const CircleBorder(),
    elevation: 3,
    shadowColor: const Color(0x33000000),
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
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(
              icon,
              size: 24,
              color: selected
                  ? (accent ? travelRose : travelInk)
                  : travelMuted,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? travelInk : travelMuted,
              ),
            ),
            const SizedBox(height: 9),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2,
              width: selected ? 32 : 0,
              color: accent ? travelRose : travelInk,
            ),
          ],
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
      color: travelSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, size: 16, color: travelMuted),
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
