import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class ThemeProvider extends ChangeNotifier {
  static const _fileName = 'agrivault_theme.txt';

  ThemeMode _themeMode = ThemeMode.light;
  bool _isLoaded = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isLoaded => _isLoaded;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> setDarkMode(bool value) async {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    await _saveTheme();
  }

  Future<File> _themeFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

  Future<void> _loadTheme() async {
    try {
      final file = await _themeFile();
      if (await file.exists()) {
        final value = (await file.readAsString()).trim();
        _themeMode = value == 'dark' ? ThemeMode.dark : ThemeMode.light;
      }
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _saveTheme() async {
    try {
      final file = await _themeFile();
      await file.writeAsString(isDarkMode ? 'dark' : 'light');
    } catch (_) {
      // Theme persistence should never block the app.
    }
  }
}
