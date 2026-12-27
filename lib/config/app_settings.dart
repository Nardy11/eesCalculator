import 'package:ees_calculator/config/storage/storage.dart';
import 'package:flutter/foundation.dart';

enum AppLanguage {
  arabic('ar', 'العربية'),
  english('en', 'English');

  const AppLanguage(this.code, this.name);
  final String code;

  /// In the language itself.
  final String name;

  bool get isRtl => this == arabic;
}

/// Language and light or dark mode, remembered on this device.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  AppLanguage _language = AppLanguage.arabic;
  bool _dark = false;

  AppLanguage get language => _language;
  bool get dark => _dark;

  void load() {
    final code = readSetting('language');
    _language = AppLanguage.values
        .firstWhere((l) => l.code == code, orElse: () => AppLanguage.arabic);
    _dark = readSetting('theme') == 'dark';
  }

  void setLanguage(AppLanguage value) {
    _language = value;
    writeSetting('language', value.code);
    notifyListeners();
  }

  void setDark(bool value) {
    _dark = value;
    writeSetting('theme', value ? 'dark' : 'light');
    notifyListeners();
  }
}

AppLanguage? _reportLanguage;

/// Every text people read goes through here, so that no text can be added in
/// one language only. What people type is never translated.
String tr(String arabic, String english) =>
    (_reportLanguage ?? AppSettings.instance.language).isRtl ? arabic : english;

/// Runs [build] with [tr] answering in [language]. Reports can be made in
/// another language than the app's. [build] must not wait for anything.
T inLanguage<T>(AppLanguage language, T Function() build) {
  final before = _reportLanguage;
  _reportLanguage = language;
  try {
    return build();
  } finally {
    _reportLanguage = before;
  }
}
