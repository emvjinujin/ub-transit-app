import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'journey_domain.dart';
import 'transit_data.dart';

/// A completed simulation summary, not a GPS trace or an actual measured ride.
class HistorySummary {
  const HistorySummary({
    required this.id,
    required this.originId,
    required this.destinationId,
    required this.completedAt,
    required this.totalMinutes,
    required this.stopCount,
    required this.transfers,
  });

  final String id;
  final String originId;
  final String destinationId;
  final DateTime completedAt;
  final int totalMinutes;
  final int stopCount;
  final int transfers;

  Map<String, Object?> toJson() => {
    'id': id,
    'originId': originId,
    'destinationId': destinationId,
    'completedAt': completedAt.toIso8601String(),
    'totalMinutes': totalMinutes,
    'stopCount': stopCount,
    'transfers': transfers,
  };

  static HistorySummary fromJson(Object? json) {
    if (json is! Map ||
        json['id'] is! String ||
        (json['id'] as String).isEmpty ||
        json['originId'] is! String ||
        stopById(json['originId'] as String) == null ||
        json['destinationId'] is! String ||
        stopById(json['destinationId'] as String) == null ||
        json['completedAt'] is! String ||
        json['totalMinutes'] is! int ||
        (json['totalMinutes'] as int) < 0 ||
        json['stopCount'] is! int ||
        (json['stopCount'] as int) < 0 ||
        json['transfers'] is! int ||
        (json['transfers'] as int) < 0) {
      throw const FormatException('Invalid sample journey summary');
    }
    return HistorySummary(
      id: json['id'] as String,
      originId: json['originId'] as String,
      destinationId: json['destinationId'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      totalMinutes: json['totalMinutes'] as int,
      stopCount: json['stopCount'] as int,
      transfers: json['transfers'] as int,
    );
  }
}

/// Manual journey progress works without network or location permission.
/// Only opted-in completed summaries are persisted. No GPS or payment data is
/// collected, and active progress deliberately lasts only for this app session.
class JourneySessionStore extends ChangeNotifier {
  JourneySessionStore._(
    this._preferences,
    this._historyEnabled,
    this._history, [
    this._saveOverride,
  ]);

  factory JourneySessionStore.forTesting({
    Future<bool> Function(Map<String, Object?> state)? saveOverride,
  }) =>
      JourneySessionStore._(null, false, [], saveOverride ?? (_) async => true);

  static const storageKey = 'ub_transit_journey_history_v1';
  static const maximumHistory = 30;
  final SharedPreferences? _preferences;
  final Future<bool> Function(Map<String, Object?> state)? _saveOverride;
  bool _historyEnabled;
  List<HistorySummary> _history;
  final List<HistorySummary> _pending = [];
  JourneyEstimate? _active;
  int _stepIndex = 0;
  int _rideStopIndex = 0;
  bool _completed = false;
  bool _isSaving = false;
  bool _disposed = false;
  int _sequence = 0;
  String? _saveError;

  JourneyEstimate? get active => _active;
  int get stepIndex => _stepIndex;
  int get rideStopIndex => _rideStopIndex;
  bool get completed => _completed;
  bool get historyEnabled => _historyEnabled;
  bool get isSaving => _isSaving;
  String? get saveError => _saveError;
  int get pendingHistoryCount => _pending.length;
  List<HistorySummary> get history => List.unmodifiable(_history);

  JourneyStep? get currentStep {
    final journey = _active;
    if (journey == null || _completed || _stepIndex >= journey.steps.length) {
      return null;
    }
    return journey.steps[_stepIndex];
  }

  int get stopsRemaining {
    final step = currentStep;
    if (step == null ||
        step.kind != JourneyStepKind.ride ||
        step.stopIds.isEmpty) {
      return 0;
    }
    return (step.stopIds.length - 1 - _rideStopIndex)
        .clamp(0, step.stopIds.length)
        .toInt();
  }

  static Future<JourneySessionStore> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
      final encoded = preferences.getString(storageKey);
      if (encoded == null) return JourneySessionStore._(preferences, false, []);
      final decoded = jsonDecode(encoded);
      if (decoded is! Map ||
          decoded['version'] != 1 ||
          decoded['enabled'] is! bool ||
          decoded['history'] is! List ||
          (decoded['history'] as List).length > maximumHistory) {
        throw const FormatException('Invalid sample journey history');
      }
      final summaries = (decoded['history'] as List)
          .map(HistorySummary.fromJson)
          .toList();
      if (summaries.map((item) => item.id).toSet().length != summaries.length ||
          (decoded['enabled'] == false && summaries.isNotEmpty)) {
        throw const FormatException('Invalid sample journey history');
      }
      return JourneySessionStore._(
        preferences,
        decoded['enabled'] as bool,
        summaries,
      );
    } catch (_) {
      final store = JourneySessionStore._(preferences, false, []);
      store._saveError =
          'Local journey history could not be read. Existing storage has not been changed.';
      return store;
    }
  }

  void start(JourneyEstimate journey) {
    if (_disposed) return;
    if (journey.steps.isEmpty || journey.plan.legs.isEmpty) {
      throw ArgumentError(
        'A sample journey must contain steps and transit legs',
      );
    }
    _active = journey;
    _stepIndex = 0;
    _rideStopIndex = 0;
    _completed = false;
    _notify();
  }

  void cancel() {
    _active = null;
    _stepIndex = 0;
    _rideStopIndex = 0;
    _completed = false;
    _notify();
  }

  /// Every tap advances one simulated event. At the exit stop a separate tap
  /// explicitly gets off before moving to a transfer or the final walk.
  Future<bool> advance() async {
    final step = currentStep;
    if (_disposed || _isSaving || step == null) return false;
    if (step.kind == JourneyStepKind.ride &&
        _rideStopIndex < step.stopIds.length - 1) {
      _rideStopIndex++;
      _notify();
      return true;
    }
    _stepIndex++;
    _rideStopIndex = 0;
    final journey = _active!;
    if (_stepIndex < journey.steps.length) {
      _notify();
      return true;
    }
    _completed = true;
    if (_historyEnabled) {
      final now = DateTime.now();
      _pending.add(
        HistorySummary(
          id: '${now.microsecondsSinceEpoch}-${_sequence++}',
          originId: journey.plan.legs.first.from.id,
          destinationId: journey.plan.legs.last.to.id,
          completedAt: now,
          totalMinutes: journey.totalMinutes,
          stopCount: journey.stopCount,
          transfers: journey.transfers,
        ),
      );
    }
    _notify();
    if (_pending.isEmpty) return true;
    return retryHistorySave();
  }

  Future<bool> retryHistorySave() async {
    if (_disposed || _isSaving) return false;
    if (_pending.isEmpty) return true;
    if (!_historyEnabled) return false;
    final pending = List<HistorySummary>.of(_pending);
    final next = <HistorySummary>[
      ...pending.reversed,
      ..._history,
    ].take(maximumHistory).toList();
    final saved = await _commit(true, next);
    if (saved) {
      final ids = pending.map((item) => item.id).toSet();
      _pending.removeWhere((item) => ids.contains(item.id));
      _notify();
    }
    return saved;
  }

  /// Turning history off also deletes previously saved summaries, after the
  /// storage layer confirms the deletion. A refused write leaves state intact.
  Future<bool> setHistoryEnabled(bool enabled) async {
    if (enabled && _historyEnabled && _pending.isNotEmpty) {
      return retryHistorySave();
    }
    final saved = await _commit(enabled, enabled ? _history : []);
    if (saved && !enabled) {
      _pending.clear();
      _notify();
    }
    return saved;
  }

  Future<bool> clearHistory() async {
    final saved = await _commit(_historyEnabled, []);
    if (saved) {
      _pending.clear();
      _notify();
    }
    return saved;
  }

  Future<bool> _commit(bool enabled, List<HistorySummary> history) async {
    if (_disposed || _isSaving) return false;
    _isSaving = true;
    _saveError = null;
    _notify();
    final state = <String, Object?>{
      'version': 1,
      'enabled': enabled,
      'history': history.map((item) => item.toJson()).toList(),
    };
    try {
      final bool saved;
      final override = _saveOverride;
      if (override != null) {
        saved = await override(state);
      } else if (_preferences != null) {
        saved = await _preferences.setString(storageKey, jsonEncode(state));
      } else {
        throw StateError('Local storage unavailable');
      }
      if (!saved) throw StateError('Local storage refused write');
      _historyEnabled = enabled;
      _history = List.of(history);
      return true;
    } catch (_) {
      _saveError =
          'Journey history could not be saved. Retry before closing the app.';
      return false;
    } finally {
      _isSaving = false;
      _notify();
    }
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
