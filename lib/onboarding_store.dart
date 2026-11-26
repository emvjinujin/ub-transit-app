import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only the introduction completion flag is stored, never authentication data.
class OnboardingStore extends ChangeNotifier {
  OnboardingStore._(this._preferences, this._completed);

  static const storageKey = 'ub_transit_onboarding_v1';
  SharedPreferences? _preferences;
  bool _completed;
  bool get completed => _completed;

  static Future<OnboardingStore> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return OnboardingStore._(
        preferences,
        preferences.getBool(storageKey) ?? false,
      );
    } catch (_) {
      return OnboardingStore._(null, false);
    }
  }

  Future<bool> complete() async {
    if (_completed) return true;
    try {
      final preferences = _preferences ??=
          await SharedPreferences.getInstance();
      if (!await preferences.setBool(storageKey, true)) return false;
      _completed = true;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
