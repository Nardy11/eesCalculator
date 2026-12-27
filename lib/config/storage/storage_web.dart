import 'package:web/web.dart' as web;

// Both can fail when the browser blocks storage; the app then uses defaults.

String? readSetting(String name) {
  try {
    return web.window.localStorage.getItem('ees.$name');
  } catch (_) {
    return null;
  }
}

void writeSetting(String name, String value) {
  try {
    web.window.localStorage.setItem('ees.$name', value);
  } catch (_) {}
}
