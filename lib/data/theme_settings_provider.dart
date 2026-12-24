import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppColorMode {
  system('Mengikuti sistem'),
  plain('Plain');

  const AppColorMode(this.label);
  final String label;
}

class ThemeSettings {
  const ThemeSettings({
    this.themeMode = ThemeMode.system,
    this.colorMode = AppColorMode.plain,
  });

  final ThemeMode themeMode;
  final AppColorMode colorMode;

  ThemeSettings copyWith({ThemeMode? themeMode, AppColorMode? colorMode}) {
    return ThemeSettings(
      themeMode: themeMode ?? this.themeMode,
      colorMode: colorMode ?? this.colorMode,
    );
  }
}

class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  static const _modeKey = 'theme_mode';
  static const _colorKey = 'theme_color_mode';

  @override
  ThemeSettings build() {
    _load();
    return const ThemeSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeName = prefs.getString(_modeKey);
    final colorName = prefs.getString(_colorKey);
    final mode =
        ThemeMode.values.where((m) => m.name == modeName).firstOrNull ??
        ThemeMode.system;
    final color =
        AppColorMode.values.where((c) => c.name == colorName).firstOrNull ??
        AppColorMode.plain;
    state = ThemeSettings(themeMode: mode, colorMode: color);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode.name);
  }

  Future<void> setColorMode(AppColorMode mode) async {
    state = state.copyWith(colorMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_colorKey, mode.name);
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
