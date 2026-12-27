/// Whether the browser asks for less movement. Flutter reads this setting on
/// phones and desktops, but not on the web.
library;

export 'reduced_motion_other.dart'
    if (dart.library.js_interop) 'reduced_motion_web.dart';
