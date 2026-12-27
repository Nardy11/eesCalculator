import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Controllers/order_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/product_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Reports/report_saver.dart';
import 'package:ees_calculator/Front%20End/start_page.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/browser.dart';
import 'package:ees_calculator/Front%20End/widgets/reduced_motion.dart';
import 'package:ees_calculator/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppSettings.instance.load();
  runApp(EesApp(
    start: () =>
        Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    auth: AuthService(),
    products: ProductService(),
    orders: OrderService(),
  ));
}

class EesApp extends StatefulWidget {
  const EesApp({
    super.key,
    required this.start,
    required this.auth,
    required this.products,
    required this.orders,
    this.reports = const ReportSaver(),
  });

  /// Runs before the first page, and again if the person retries.
  final Future<void> Function() start;
  final AuthService auth;
  final ProductService products;
  final OrderService orders;
  final ReportSaver reports;

  @override
  State<EesApp> createState() => _EesAppState();
}

class _EesAppState extends State<EesApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final _observers = setUpBrowserHistory(_navigator);
  final _settings = AppSettings.instance;

  String get _title =>
      tr('EES | حاسبة تكلفة الكابلات', 'EES | Cable cost calculator');

  @override
  void initState() {
    super.initState();
    _settings.addListener(_settingsChanged);
    _describe();
  }

  @override
  void dispose() {
    _settings.removeListener(_settingsChanged);
    super.dispose();
  }

  void _describe() => describePage(
      language: _settings.language.code, dark: _settings.dark, title: _title);

  /// Texts and colours are read while building, so every page is built again.
  /// What has been typed is kept.
  void _settingsChanged() {
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    rebuild(context as Element);
    _describe();
  }

  @override
  Widget build(BuildContext context) => AppServices(
        auth: widget.auth,
        products: widget.products,
        orders: widget.orders,
        reports: widget.reports,
        child: MaterialApp(
          navigatorKey: _navigator,
          navigatorObservers: _observers,
          title: _title,
          debugShowCheckedModeBanner: false,
          theme: buildEesTheme(),
          // The language also sets the direction of every page.
          locale: Locale(_settings.language.code),
          supportedLocales: [
            for (final language in AppLanguage.values) Locale(language.code),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    media.disableAnimations || browserPrefersReducedMotion,
              ),
              child: child!,
            );
          },
          home: StartPage(start: widget.start),
        ),
      );
}
