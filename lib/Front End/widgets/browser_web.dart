import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart' as web;

/// Tells the page around the app which language and colours are in use.
/// `web/login.css` follows `data-theme`.
void describePage({
  required String language,
  required bool dark,
  required String title,
}) {
  final root = web.document.documentElement!;
  root.setAttribute('lang', language);
  root.setAttribute('data-theme', dark ? 'dark' : 'light');
  web.document.title = title;
}

/// Gives every page and dialog its own entry in the browser's history, so that
/// swiping back or pressing the browser's back button goes back one page.
///
/// Flutter's own way keeps a single entry for the whole app. Browsers skip that
/// entry when the person has not touched the page since the last step back, and
/// then they leave the site.
List<NavigatorObserver> setUpBrowserHistory(GlobalKey<NavigatorState> key) {
  // Switches Flutter's own history off.
  setUrlStrategy(null);
  return [_BrowserHistory(key)];
}

class _BrowserHistory extends NavigatorObserver {
  _BrowserHistory(this._key) {
    _write(replace: true);
    web.window.addEventListener('popstate', _onPopState.toJS);
  }

  final GlobalKey<NavigatorState> _key;

  /// Pages and dialogs open above the first page.
  int _depth = -1;

  /// Which history entry the browser is on; 0 belongs to the first page.
  int _entry = 0;

  /// Waiting for the browser to finish a move that we asked for.
  bool _moving = false;
  Timer? _timer;
  Timer? _moveTimeout;

  static const _name = 'eesPage';

  void _write({bool replace = false}) {
    final state = JSObject()..[_name] = _entry.toJS;
    replace
        ? web.window.history.replaceState(state, '')
        : web.window.history.pushState(state, '');
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(1);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(-1);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(-1);

  void _changed(int by) {
    _depth += by;
    // Waits a moment, because one tap can close a dialog and open a page.
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 40), _match);
  }

  /// Moves the browser to the entry of the page that is showing.
  void _match() {
    final target = _depth < 0 ? 0 : _depth;
    if (_moving || _entry == target) return;
    while (_entry < target) {
      _entry++;
      _write();
    }
    if (_entry > target) {
      _moving = true;
      web.window.history.go(target - _entry);
      // In case the browser has nowhere to go.
      _moveTimeout?.cancel();
      _moveTimeout = Timer(const Duration(seconds: 1), () => _moving = false);
    }
  }

  void _onPopState(web.PopStateEvent event) {
    final state = event.state;
    final entry =
        state.isA<JSObject>() ? (state! as JSObject)[_name].dartify() : null;
    _entry = entry is num ? entry.toInt() : 0;
    if (_moving) {
      _moveTimeout?.cancel();
      _moving = false;
      _match();
      return;
    }
    _goBack();
  }

  /// The person went back. A page may refuse, for example to ask about unsaved
  /// changes; [_match] then puts the browser's entry back.
  Future<void> _goBack() async {
    while (_depth > _entry) {
      final before = _depth;
      await _key.currentState?.maybePop();
      if (_depth >= before) break;
    }
    _match();
  }
}
