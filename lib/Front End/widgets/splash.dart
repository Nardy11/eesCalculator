/// Tells the loading screen in `web/index.html` that the app is ready.
library;

export 'splash_other.dart' if (dart.library.js_interop) 'splash_web.dart';
