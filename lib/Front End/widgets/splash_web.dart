import 'dart:js_interop';

@JS('eesReady')
external JSFunction? get _eesReady;

void endSplash() => _eesReady?.callAsFunction();
