/// Basemap configuration only. Transit routes, traffic and GPS have their own
/// sources; changing tile providers must not change the journey calculation.
abstract class MapSource {
  const MapSource();
  bool get tilesEnabled;
  String get urlTemplate;
  String get attribution;
  Uri get attributionUri;
  String get userAgent => 'mn.ubtransit.ub_transit_app';
}

class OpenStreetMapSource extends MapSource {
  const OpenStreetMapSource();
  @override
  bool get tilesEnabled => true;
  @override
  String get urlTemplate => const String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );
  @override
  String get attribution => '© OpenStreetMap contributors';
  @override
  Uri get attributionUri =>
      Uri.parse('https://www.openstreetmap.org/copyright');
}

/// A deterministic offline mode for tests and low-connectivity demonstrations.
/// The searchable directory and ordered-stop journey instructions still work.
class OfflineMapSource extends OpenStreetMapSource {
  const OfflineMapSource();
  @override
  bool get tilesEnabled => false;
}
