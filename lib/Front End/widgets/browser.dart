/// What the app needs from the browser. Does nothing on other platforms.
library;

export 'browser_other.dart' if (dart.library.js_interop) 'browser_web.dart';
