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
  bool _showMap = false;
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
      _showMap = false;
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

  void _setMap(bool show) {
    FocusScope.of(context).unfocus();
    setState(() {
      _showMap = show;
      _mapReady = false;
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) => ColoredBox(
      color: Colors.white,
      child: SafeArea(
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
                  final mapAvailable =
                      widget.mapSource.tilesEnabled &&
                      local.isNotEmpty &&
                      constraints.maxHeight >= 330 &&
                      MediaQuery.viewInsetsOf(context).bottom == 0;
                  final showMap = mapAvailable && _showMap;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween<double>(
                                    begin: .985,
                                    end: 1,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: showMap
                              ? KeyedSubtree(
                                  key: const ValueKey('map'),
                                  child: _mapView(places, local),
                                )
                              : KeyedSubtree(
                                  key: const ValueKey('list'),
                                  child: _listView(places),
                                ),
                        ),
                      ),
                      if (mapAvailable && !showMap)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: travelNavInset(context),
                          child: Center(
                            child: TravelFloatingPill(
                              icon: Icons.map_rounded,
                              label: _t('Газрын зураг', 'Map'),
                              onTap: () => _setMap(true),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.xs, 0),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: travelRose,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: Space.md),
              const Expanded(
                child: Text(
                  'UB Smart Transit',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                    color: travelInk,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.store.isSaving
                    ? null
                    : () async {
                        final saved = await widget.store.setEnglish(!_english);
                        if (mounted && !saved) {
                          _showStoreError(context, widget.store);
                        }
                      },
                style: TextButton.styleFrom(
                  foregroundColor: travelInk,
                  minimumSize: const Size(48, 48),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  _english ? 'MN' : 'EN',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                tooltip: _t('Цэс', 'Menu'),
                onPressed: widget.onMenu,
                icon: const Icon(Icons.menu_rounded, color: travelInk),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.xs, Space.page, 0),
          child: TextField(
            controller: _query,
            onChanged: (_) => setState(() => _selectedId = null),
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16, color: travelInk),
            decoration: InputDecoration(
              hintText: _t('Хаашаа очих вэ?', 'Where would you like to go?'),
              hintStyle: const TextStyle(fontSize: 16, color: travelMuted),
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 6),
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
                      icon: const Icon(
                        Icons.cancel_rounded,
                        size: 20,
                        color: travelMuted,
                      ),
                    ),
              filled: true,
              fillColor: travelChipGrey,
              constraints: const BoxConstraints(minHeight: 52),
              contentPadding: const EdgeInsets.symmetric(
                vertical: Space.md + 2,
                horizontal: Space.lg,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(color: travelRose, width: 1.5),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: Space.sm),
                child: TravelChip(
                  label: _t('Жуулчны сонголт', 'Visitor picks'),
                  icon: Icons.auto_awesome_outlined,
                  selected: _visitorPicks,
                  onTap: () => setState(() {
                    _visitorPicks = !_visitorPicks;
                    _selectedId = null;
                  }),
                ),
              ),
              for (final category in DiscoveryCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: Space.sm),
                  child: TravelChip(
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
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _mapView(List<DiscoveryPlace> places, List<DiscoveryPlace> local) {
    final selected = local
        .where((place) => place.id == _selectedId)
        .firstOrNull;
    final points = local.map((p) => LatLng(p.lat!, p.lon!)).toList();
    final shown = selected ?? local.first;
    final position = local.indexOf(shown) + 1;
    return Stack(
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
                    padding: const EdgeInsets.fromLTRB(42, 70, 70, 190),
                  )
                : null,
            onMapReady: () => _mapReady = true,
            onTap: (_, _) => setState(() => _selectedId = null),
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
                    width: 56,
                    height: 56,
                    child: _MapPin(
                      icon: _categoryIcon(place.category),
                      label: place.name(_english),
                      selected: _selectedId == place.id,
                      onTap: () => setState(() => _selectedId = place.id),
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
                        style: const TextStyle(fontSize: 10, color: travelInk),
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
          left: Space.page,
          top: Space.md,
          child: Pressable(
            onTap: () => _setMap(false),
            scale: .93,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: travelCardShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.format_list_bulleted_rounded, size: 18),
                  const SizedBox(width: 7),
                  Text(
                    _t('Жагсаалт (${places.length})', 'List (${places.length})'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: Space.page,
          top: Space.md,
          child: _MapControlGroup(
            children: [
              _MapControl(
                icon: Icons.add_rounded,
                tooltip: _t('Ойртуулах', 'Zoom in'),
                onPressed: () => _zoom(1),
              ),
              _MapControl(
                icon: Icons.remove_rounded,
                tooltip: _t('Холдуулах', 'Zoom out'),
                onPressed: () => _zoom(-1),
              ),
              _MapControl(
                icon: Icons.my_location_rounded,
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
            left: 16,
            right: 76,
            top: 64,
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
        Positioned(
          left: 0,
          right: 0,
          bottom: travelNavInset(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TravelDarkPill(
                label: _t(
                  '$position / ${local.length}',
                  '$position of ${local.length}',
                ),
              ),
              const SizedBox(height: Space.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, .2),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: _PlaceCard(
                    key: ValueKey(shown.id),
                    place: shown,
                    store: widget.store,
                    onOpen: () => _open(shown),
                    compact: true,
                    onClose: selected == null
                        ? null
                        : () => setState(() => _selectedId = null),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _listView(List<DiscoveryPlace> places) => ListView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    // Room for the floating Map pill and the glass navigation bar.
    padding: EdgeInsets.fromLTRB(
      Space.page,
      Space.xs,
      Space.page,
      travelNavInset(context) + 48 + Space.xl,
    ),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              _query.text.trim().isNotEmpty
                  ? _t('${places.length} үр дүн', '${places.length} results')
                  : _t('${places.length} газар', '${places.length} places'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            _visitorPicks
                ? _t('Жуулчны сонголт', 'Visitor picks')
                : _t('Хамааралтай', 'Most relevant'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        ],
      ),
      const SizedBox(height: Space.lg),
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
            padding: const EdgeInsets.only(bottom: Space.xl),
            child: _PlaceCard(
              place: place,
              store: widget.store,
              onOpen: () => _open(place),
            ),
          ),
        ),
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

/// Round map pin that grows and turns dark when selected.
class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    selected: selected,
    child: Tooltip(
      message: label,
      child: Pressable(
        onTap: onTap,
        scale: .9,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            width: selected ? 50 : 40,
            height: selected ? 50 : 40,
            decoration: BoxDecoration(
              color: selected ? travelInk : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Colors.white : const Color(0x14000000),
                width: selected ? 3 : 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: selected ? 24 : 20,
              color: selected ? Colors.white : travelInk,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Vertical white pill holding map controls, separated by hairlines.
class _MapControlGroup extends StatelessWidget {
  const _MapControlGroup({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      boxShadow: travelCardShadow,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Container(width: 24, height: 1, color: travelBorder),
          children[i],
        ],
      ],
    ),
  );
}

class _MapControl extends StatelessWidget {
  const _MapControl({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    constraints: const BoxConstraints(minWidth: 50, minHeight: 50),
    icon: Icon(icon, color: travelInk, size: 22),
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
    this.onClose,
  });
  final DiscoveryPlace place;
  final TravelStore store;
  final VoidCallback onOpen;
  final bool compact;
  final VoidCallback? onClose;

  List<String> get _routeCodes => place.stopId == null
      ? const []
      : demoRoutes
            .where((route) => route.stopIds.contains(place.stopId))
            .map((route) => route.code)
            .toList();

  Widget _meta(bool english) {
    final color = switch (place.category) {
      DiscoveryCategory.sights => const Color(0xFFF08A5D),
      DiscoveryCategory.shopping => const Color(0xFFE9A23B),
      DiscoveryCategory.stops => travelRose,
      DiscoveryCategory.intercity => const Color(0xFF3FA66B),
      DiscoveryCategory.all => travelMuted,
    };
    final codes = _routeCodes;
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            [
              discoveryCategoryName(place.category, english),
              if (codes.isNotEmpty) codes.join(', '),
              if (place.travelPlaceId != null)
                travelText(english, 'Хот хоорондын аялал', 'Intercity trip'),
            ].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.33, color: travelMuted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final english = store.english;
    if (compact) {
      return Pressable(
        onTap: onOpen,
        scale: .98,
        child: Container(
          height: 112,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2A000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 108,
                child: _PlacePhoto(place: place, iconSize: 30),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _meta(english),
                      const SizedBox(height: 5),
                      Text(
                        place.name(english),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        place.description(english),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: travelMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (onClose != null)
                    IconButton(
                      tooltip: travelText(english, 'Хаах', 'Close'),
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, size: 20),
                    )
                  else
                    const SizedBox(height: 48),
                  _SavePlaceButton(place: place, store: store),
                ],
              ),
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
            aspectRatio: 1.42,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  Positioned.fill(child: _PlacePhoto(place: place, iconSize: 54)),
                  if (place.visitorPick)
                    Positioned(
                      left: Space.md,
                      top: Space.md,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome_outlined, size: 15),
                            const SizedBox(width: 6),
                            Text(
                              travelText(english, 'Жуулчны сонголт', 'Visitor pick'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _SavePlaceButton(
                      place: place,
                      store: store,
                      overlay: true,
                    ),
                  ),
                  if (place.stopId != null || place.travelPlaceId != null)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: TravelMiniMap(seed: place.id.hashCode.abs()),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          Text(
            place.name(english),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          Text(
            place.description(english),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.43, color: travelMuted),
          ),
          const SizedBox(height: Space.xs),
          _meta(english),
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
      return TravelPhotoButton(
        tooltip: label,
        onPressed: store.isSaving ? null : toggle,
        child: AnimatedHeart(
          saved: saved,
          size: 20,
          overlay: false,
          color: travelRose,
        ),
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: store.isSaving ? null : toggle,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: AnimatedHeart(saved: saved, size: 22, overlay: false, color: travelRose),
    );
  }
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
