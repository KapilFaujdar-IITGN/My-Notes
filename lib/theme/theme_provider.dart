import 'package:flutter/material.dart';

/// Enum representing the app theme mode options.
enum AppThemeMode { system, light, dark }

/// Provider class to manage theme state and switching.
class ThemeProvider extends ChangeNotifier {
  AppThemeMode _themeMode = AppThemeMode.system;

  /// Whether gradient theme is enabled.
  bool _useGradient = false;

  /// Get current custom app theme mode.
  AppThemeMode get themeMode => _themeMode;

  /// Check if dark mode is currently active.
  bool get isDarkMode {
    if (_themeMode == AppThemeMode.system) {
      final brightness = WidgetsBinding.instance.window.platformBrightness;
      return brightness == Brightness.dark;
    }
    return _themeMode == AppThemeMode.dark;
  }

  /// Set custom app theme mode.
  void setTheme(AppThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  /// Toggle gradient theme.
  void toggleGradient(bool enabled) {
    _useGradient = enabled;
    notifyListeners();
  }

  /// Check if gradient theme is enabled.
  bool get useGradient => _useGradient;

  /// Convert custom theme enum to Flutter's ThemeMode.
  ThemeMode get materialThemeMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  /// For radio button binding.
  AppThemeMode get currentAppTheme => _themeMode;
}
