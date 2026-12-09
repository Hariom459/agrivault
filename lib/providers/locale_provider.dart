import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class LocaleProvider extends ChangeNotifier {
  static const _fileName = 'agrivault_locale.txt';

  String _languageCode = 'en';

  String get languageCode => _languageCode;
  bool get isHindi => _languageCode == 'hi';

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> setHindi(bool value) async {
    _languageCode = value ? 'hi' : 'en';
    notifyListeners();
    await _saveLocale();
  }

  Future<File> _localeFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> _loadLocale() async {
    try {
      final file = await _localeFile();
      if (await file.exists()) {
        final code = (await file.readAsString()).trim();
        _languageCode = code == 'hi' ? 'hi' : 'en';
        notifyListeners();
      }
    } catch (_) {
      _languageCode = 'en';
    }
  }

  Future<void> _saveLocale() async {
    try {
      final file = await _localeFile();
      await file.writeAsString(_languageCode);
    } catch (_) {
      // Locale persistence should never block UI.
    }
  }
}
