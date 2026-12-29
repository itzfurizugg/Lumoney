import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/currency_format.dart';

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
    this.currencyStyle = CurrencyStyle.rupiah,
  });

  final ThemeMode themeMode;
  final AppColorMode colorMode;
  final CurrencyStyle currencyStyle;

  ThemeSettings copyWith({
    ThemeMode? themeMode,
    AppColorMode? colorMode,
    CurrencyStyle? currencyStyle,
  }) {
    return ThemeSettings(
      themeMode: themeMode ?? this.themeMode,
      colorMode: colorMode ?? this.colorMode,
      currencyStyle: currencyStyle ?? this.currencyStyle,
    );
  }
}

class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  static const _modeKey = 'theme_mode';
  static const _colorKey = 'theme_color_mode';
  static const _currencyKey = 'currency_style';

  @override
  ThemeSettings build() {
    _load();
    return const ThemeSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeName = prefs.getString(_modeKey);
    final colorName = prefs.getString(_colorKey);
    final currencyName = prefs.getString(_currencyKey);
    final mode =
        ThemeMode.values.where((m) => m.name == modeName).firstOrNull ??
        ThemeMode.system;
    final color =
        AppColorMode.values.where((c) => c.name == colorName).firstOrNull ??
        AppColorMode.plain;
    final currency =
        CurrencyStyle.values.where((c) => c.name == currencyName).firstOrNull ??
        CurrencyStyle.rupiah;
    CurrencyFormat.setStyle(currency);
    state = ThemeSettings(
      themeMode: mode,
      colorMode: color,
      currencyStyle: currency,
    );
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

  Future<void> setCurrencyStyle(CurrencyStyle style) async {
    CurrencyFormat.setStyle(style);
    state = state.copyWith(currencyStyle: style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, style.name);
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
