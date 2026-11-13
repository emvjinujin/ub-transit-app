import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'discovery_data.dart';
import 'travel_data.dart';

/// Device-local travel preferences. A profile name is a nickname, not an
/// authenticated account; no passwords, phone numbers or credentials are kept.
class TravelStore extends ChangeNotifier {
  TravelStore._(this._preferences, this._state);

  static const storageKey = 'ub_transit_travel_preferences_v1';

  final SharedPreferences? _preferences;
  _TravelState _state;
  bool _isSaving = false;
  bool _disposed = false;
  String? _errorMn;
  String? _errorEn;

  bool get english => _state.english;
  Set<String> get savedJourneyIds => Set.unmodifiable(_state.savedJourneyIds);
  Set<String> get savedPlaceIds => Set.unmodifiable(_state.savedPlaceIds);
  String? get profileName => _state.profileName;
  bool get isSaving => _isSaving;
  String? get error => english ? _errorEn : _errorMn;

  static Future<TravelStore> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(storageKey);
      final state = stored == null
          ? const _TravelState()
          : _TravelState.fromJson(jsonDecode(stored));
      return TravelStore._(preferences, state);
    } catch (_) {
      final store = TravelStore._(preferences, const _TravelState());
      if (preferences == null) {
        store._setError(
          'Хадгалах сан нээгдсэнгүй. Аппыг дахин нээгээд оролдоорой.',
          'Local storage could not be opened. Reopen the app and try again.',
        );
      } else {
        store._setError(
          'Хадгалсан тохиргоог уншиж чадсангүй. Анхны тохиргоог нээлээ.',
          'Saved preferences could not be read. Default preferences were loaded.',
        );
      }
      return store;
    }
  }

  Future<bool> setEnglish(bool value) =>
      _commit(_state.copyWith(english: value));

  Future<bool> setProfileName(String? value) async {
    final trimmed = value?.trim();
    final name = trimmed == null || trimmed.isEmpty ? null : trimmed;
    if (!_validProfileName(name)) {
      _setError(
        'Нэр 40 хүртэл тэмдэгт байна. Шинэ мөр болон удирдлагын тэмдэгт оруулахгүй.',
        'Use up to 40 characters for your name, without line breaks or control characters.',
      );
      _notify();
      return false;
    }
    return _commit(
      _state.copyWith(profileName: name, replaceProfileName: true),
    );
  }

  Future<bool> toggleSaved(String id) async {
    if (travelJourneyById(id) == null) {
      _setError('Аялал олдсонгүй.', 'This journey could not be found.');
      _notify();
      return false;
    }
    final ids = {..._state.savedJourneyIds};
    if (!ids.remove(id)) ids.add(id);
    return _commit(_state.copyWith(savedJourneyIds: ids));
  }

  Future<bool> toggleSavedPlace(String id) async {
    if (discoveryPlaceById(id) == null) {
      _setError('Газар олдсонгүй.', 'This place could not be found.');
      _notify();
      return false;
    }
    final ids = {..._state.savedPlaceIds};
    if (!ids.remove(id)) ids.add(id);
    return _commit(_state.copyWith(savedPlaceIds: ids));
  }

  Future<bool> _commit(_TravelState next) async {
    if (_disposed) return false;
    if (_isSaving) {
      _setError(
        'Өмнөх өөрчлөлт хадгалагдаж байна. Түр хүлээнэ үү.',
        'The previous change is still saving. Please wait.',
      );
      _notify();
      return false;
    }
    final preferences = _preferences;
    if (preferences == null) {
      _setError(
        'Хадгалах сан нээгдсэнгүй. Аппыг дахин нээгээд оролдоорой.',
        'Local storage could not be opened. Reopen the app and try again.',
      );
      _notify();
      return false;
    }
    _isSaving = true;
    _errorMn = null;
    _errorEn = null;
    _notify();
    try {
      final saved = await preferences.setString(
        storageKey,
        jsonEncode(next.toJson()),
      );
      if (!saved) throw StateError('Local storage refused write');
      // Only expose the new state after storage confirms that it was saved.
      _state = next;
      return true;
    } catch (_) {
      _setError(
        'Өөрчлөлтийг хадгалж чадсангүй. Дахин оролдоорой.',
        'Your change could not be saved. Please try again.',
      );
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  void _setError(String mn, String en) {
    _errorMn = mn;
    _errorEn = en;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

bool _validProfileName(String? name) =>
    name == null ||
    (name.trim().isNotEmpty &&
        name == name.trim() &&
        name.runes.length <= 40 &&
        !RegExp(r'[\x00-\x1F\x7F]').hasMatch(name));

class _TravelState {
  const _TravelState({
    this.english = false,
    this.savedJourneyIds = const {},
    this.savedPlaceIds = const {},
    this.profileName,
  });

  final bool english;
  final Set<String> savedJourneyIds;
  final Set<String> savedPlaceIds;
  final String? profileName;

  _TravelState copyWith({
    bool? english,
    Set<String>? savedJourneyIds,
    Set<String>? savedPlaceIds,
    String? profileName,
    bool replaceProfileName = false,
  }) => _TravelState(
    english: english ?? this.english,
    savedJourneyIds: savedJourneyIds ?? this.savedJourneyIds,
    savedPlaceIds: savedPlaceIds ?? this.savedPlaceIds,
    profileName: replaceProfileName ? profileName : this.profileName,
  );

  Map<String, Object?> toJson() => {
    'version': 1,
    'english': english,
    'savedJourneyIds': savedJourneyIds.toList()..sort(),
    'savedPlaceIds': savedPlaceIds.toList()..sort(),
    'profileName': profileName,
  };

  static _TravelState fromJson(Object? decoded) {
    if (decoded is! Map) throw const FormatException('Invalid preferences');
    final language = decoded['english'];
    final saved = decoded['savedJourneyIds'];
    final savedPlaces = decoded.containsKey('savedPlaceIds')
        ? decoded['savedPlaceIds']
        : const <Object?>[];
    final profile = decoded['profileName'];
    if (decoded['version'] != 1 ||
        language is! bool ||
        saved is! List ||
        saved.length > travelJourneys.length ||
        saved.any((id) => id is! String || travelJourneyById(id) == null) ||
        savedPlaces is! List ||
        savedPlaces.length > discoveryPlaces.length ||
        savedPlaces.any(
          (id) => id is! String || discoveryPlaceById(id) == null,
        ) ||
        (profile != null && profile is! String)) {
      throw const FormatException('Invalid preferences');
    }
    final name = profile as String?;
    if (!_validProfileName(name)) {
      throw const FormatException('Invalid profile name');
    }
    final ids = saved.cast<String>().toSet();
    if (ids.length != saved.length) {
      throw const FormatException('Duplicate saved journey');
    }
    final placeIds = savedPlaces.cast<String>().toSet();
    if (placeIds.length != savedPlaces.length) {
      throw const FormatException('Duplicate saved place');
    }
    return _TravelState(
      english: language,
      savedJourneyIds: ids,
      savedPlaceIds: placeIds,
      profileName: name,
    );
  }
}
