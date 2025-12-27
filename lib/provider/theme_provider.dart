import 'package:flutter/material.dart';
import '../common/constants.dart';


/// BOC: Theme Notifier Class
/// PURPOSE: To manage the theme of the application.
/// BY: Anurag Chauhan on 22-04-2024
/// TASK ID: 148845
class ThemeNotifier extends ChangeNotifier {
  ThemeData _currentTheme = kTabThemes[0]; // Initial theme
  ThemeMode _themeMode = ThemeMode.light; // Default theme mode
  ThemeData getTheme() => _currentTheme;

  ThemeMode getThemeMode() => _themeMode;

  void setTheme(ThemeData theme, ThemeMode mode) {
    _currentTheme = theme;
    _themeMode = mode;
    notifyListeners();
  }
}