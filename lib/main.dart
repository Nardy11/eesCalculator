import 'package:ees_calculator/Back%20End/Controllers/order_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/product_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Reports/report_saver.dart';
import 'package:ees_calculator/Front%20End/start_page.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/reduced_motion.dart';
import 'package:ees_calculator/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(EesApp(
    start: () =>
        Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    auth: AuthService(),
    products: ProductService(),
    orders: OrderService(),
  ));
}

class EesApp extends StatelessWidget {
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
  Widget build(BuildContext context) => AppServices(
        auth: auth,
        products: products,
        orders: orders,
        reports: reports,
        child: MaterialApp(
          title: 'EES | حاسبة تكلفة الكابلات',
          debugShowCheckedModeBanner: false,
          theme: buildEesTheme(),
          // Arabic also makes every page right to left.
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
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
          home: StartPage(start: start),
        ),
      );
}
