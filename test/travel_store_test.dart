import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ub_transit_app/discovery_data.dart';
import 'package:ub_transit_app/travel_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('new preferences begin with no saved places', () async {
    final store = await _loadStore();
    expect(store.savedPlaceIds, isEmpty);
    expect(store.savedJourneyIds, isEmpty);
    expect(store.english, isFalse);
    expect(store.profileName, isNull);
    expect(store.error, isNull);
  });

  test(
    'saved places toggle, persist and reload with other preferences',
    () async {
      final store = await _loadStore();
      expect(await store.setEnglish(true), isTrue);
      expect(await store.setProfileName('Номин'), isTrue);
      expect(await store.toggleSaved('ub_darkhan_bus'), isTrue);
      expect(await store.toggleSavedPlace('sukhbaatar'), isTrue);
      expect(await store.toggleSavedPlace('travel_murun'), isTrue);
      expect(store.savedPlaceIds, {'sukhbaatar', 'travel_murun'});
      expect(store.isSaving, isFalse);

      final preferences = await SharedPreferences.getInstance();
      final decoded =
          jsonDecode(preferences.getString(TravelStore.storageKey)!) as Map;
      expect(decoded['version'], 1);
      expect(decoded['savedPlaceIds'], ['sukhbaatar', 'travel_murun']);
      expect(decoded['savedJourneyIds'], ['ub_darkhan_bus']);
      expect(decoded['english'], isTrue);
      expect(decoded['profileName'], 'Номин');

      final reloaded = await _loadStore();
      expect(reloaded.savedPlaceIds, {'sukhbaatar', 'travel_murun'});
      expect(reloaded.savedJourneyIds, {'ub_darkhan_bus'});
      expect(reloaded.english, isTrue);
      expect(reloaded.profileName, 'Номин');
      expect(await reloaded.toggleSavedPlace('sukhbaatar'), isTrue);
      final afterRemoval = await _loadStore();
      expect(afterRemoval.savedPlaceIds, {'travel_murun'});
      expect(afterRemoval.savedJourneyIds, {'ub_darkhan_bus'});
      expect(afterRemoval.english, isTrue);
      expect(afterRemoval.profileName, 'Номин');
    },
  );

  test(
    'old v1 payload without savedPlaceIds preserves existing values',
    () async {
      SharedPreferences.setMockInitialValues({
        TravelStore.storageKey: jsonEncode(_legacyPreferences),
      });
      final store = await _loadStore();
      expect(store.savedPlaceIds, isEmpty);
      expect(store.savedJourneyIds, {'ub_darkhan_bus'});
      expect(store.english, isTrue);
      expect(store.profileName, 'Nomin');
      expect(store.error, isNull);

      expect(await store.toggleSavedPlace('zaisan'), isTrue);
      final reloaded = await _loadStore();
      expect(reloaded.savedPlaceIds, {'zaisan'});
      expect(reloaded.savedJourneyIds, {'ub_darkhan_bus'});
      expect(reloaded.english, isTrue);
      expect(reloaded.profileName, 'Nomin');
      final preferences = await SharedPreferences.getInstance();
      final decoded =
          jsonDecode(preferences.getString(TravelStore.storageKey)!) as Map;
      expect(decoded['version'], 1);
      expect(decoded['savedPlaceIds'], ['zaisan']);
    },
  );

  test('invalid place IDs never alter persisted or exposed state', () async {
    final store = await _loadStore();
    await store.toggleSavedPlace('dragon');
    await store.toggleSaved('ub_darkhan_bus');
    final preferences = await SharedPreferences.getInstance();
    final before = preferences.getString(TravelStore.storageKey);
    for (final id in ['', 'missing', 'ub_darkhan_bus']) {
      expect(await store.toggleSavedPlace(id), isFalse);
      expect(store.savedPlaceIds, {'dragon'});
      expect(store.savedJourneyIds, {'ub_darkhan_bus'});
      expect(preferences.getString(TravelStore.storageKey), before);
      expect(store.error, isNotNull);
      expect(store.isSaving, isFalse);
    }
  });

  test('saved-place getter does not expose a mutable state set', () async {
    final store = await _loadStore();
    await store.toggleSavedPlace('dragon');
    expect(() => store.savedPlaceIds.add('sapporo'), throwsUnsupportedError);
    expect(() => store.savedPlaceIds.clear(), throwsUnsupportedError);
    expect(store.savedPlaceIds, {'dragon'});
  });

  final corruptValues = <String, Object>{
    'malformed JSON': '{not JSON',
    'non-object JSON': jsonEncode([]),
    'wrong stored value type': 42,
    'unsupported version': jsonEncode({..._legacyPreferences, 'version': 2}),
    'null place list': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': null,
    }),
    'non-list place value': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': 'dragon',
    }),
    'unknown place ID': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': ['missing'],
    }),
    'non-string place ID': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': [7],
    }),
    'duplicate place ID': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': ['dragon', 'dragon'],
    }),
    'oversized place list': jsonEncode({
      ..._legacyPreferences,
      'savedPlaceIds': List.filled(discoveryPlaces.length + 1, 'dragon'),
    }),
  };

  for (final entry in corruptValues.entries) {
    test('corrupted input: ${entry.key} falls back and can recover', () async {
      SharedPreferences.setMockInitialValues({
        TravelStore.storageKey: entry.value,
      });
      final store = await _loadStore();
      expect(store.savedPlaceIds, isEmpty);
      expect(store.savedJourneyIds, isEmpty);
      expect(store.english, isFalse);
      expect(store.profileName, isNull);
      expect(store.error, isNotNull);

      expect(await store.toggleSavedPlace('dragon'), isTrue);
      expect(store.error, isNull);
      final recovered = await _loadStore();
      expect(recovered.savedPlaceIds, {'dragon'});
      expect(recovered.error, isNull);
    });
  }
}

const _legacyPreferences = <String, Object?>{
  'version': 1,
  'english': true,
  'savedJourneyIds': ['ub_darkhan_bus'],
  'profileName': 'Nomin',
};

Future<TravelStore> _loadStore() async {
  final store = await TravelStore.load();
  addTearDown(store.dispose);
  return store;
}
