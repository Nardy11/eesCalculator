import 'package:flutter/widgets.dart';

/// Phones and desktops handle the back gesture themselves.
List<NavigatorObserver> setUpBrowserHistory(GlobalKey<NavigatorState> key) =>
    const [];

void describePage({
  required String language,
  required bool dark,
  required String title,
}) {}
