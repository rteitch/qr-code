import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final bool autoZoomEnabled;
  final bool hapticEnabled;
  final bool saveHistoryEnabled;

  const SettingsState({
    this.autoZoomEnabled = true,
    this.hapticEnabled = true,
    this.saveHistoryEnabled = true,
  });

  SettingsState copyWith({
    bool? autoZoomEnabled,
    bool? hapticEnabled,
    bool? saveHistoryEnabled,
  }) {
    return SettingsState(
      autoZoomEnabled: autoZoomEnabled ?? this.autoZoomEnabled,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      saveHistoryEnabled: saveHistoryEnabled ?? this.saveHistoryEnabled,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  static const _keyAutoZoom = 'settings_auto_zoom';
  static const _keyHaptic = 'settings_haptic';
  static const _keySaveHistory = 'settings_save_history';

  final SharedPreferences? _prefs;

  SettingsNotifier(this._prefs)
      : super(
          SettingsState(
            autoZoomEnabled: _prefs?.getBool(_keyAutoZoom) ?? true,
            hapticEnabled: _prefs?.getBool(_keyHaptic) ?? true,
            saveHistoryEnabled: _prefs?.getBool(_keySaveHistory) ?? true,
          ),
        );

  Future<void> setAutoZoom(bool enabled) async {
    state = state.copyWith(autoZoomEnabled: enabled);
    await _prefs?.setBool(_keyAutoZoom, enabled);
  }

  Future<void> setHaptic(bool enabled) async {
    state = state.copyWith(hapticEnabled: enabled);
    await _prefs?.setBool(_keyHaptic, enabled);
  }

  Future<void> setSaveHistory(bool enabled) async {
    state = state.copyWith(saveHistoryEnabled: enabled);
    await _prefs?.setBool(_keySaveHistory, enabled);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(prefs);
});
