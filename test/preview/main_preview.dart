import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/main.dart';
import 'package:flutter/material.dart';

import '../support/fakes.dart';

/// The real app with sample data and no Firebase. Sign in with any email and
/// the password "secret".
///
///     flutter run -d chrome -t test/preview/main_preview.dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppSettings.instance.load();
  runApp(EesApp(
    start: () async {},
    auth: FakeAuth(delay: const Duration(milliseconds: 700)),
    products:
        FakeProducts(sampleDocuments, delay: const Duration(milliseconds: 900)),
    orders: FakeOrders(sampleOrders, delay: const Duration(milliseconds: 600)),
  ));
}
