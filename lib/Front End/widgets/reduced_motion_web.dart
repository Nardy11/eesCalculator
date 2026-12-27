import 'package:web/web.dart' as web;

bool get browserPrefersReducedMotion =>
    web.window.matchMedia('(prefers-reduced-motion: reduce)').matches;
