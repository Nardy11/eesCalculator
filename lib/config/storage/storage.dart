/// Remembers small settings in the browser. Other platforms forget them when
/// the app closes.
library;

export 'storage_other.dart' if (dart.library.js_interop) 'storage_web.dart';
