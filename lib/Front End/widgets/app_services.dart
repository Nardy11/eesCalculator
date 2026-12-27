import 'package:ees_calculator/Back%20End/Controllers/order_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/product_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Reports/report_saver.dart';
import 'package:flutter/widgets.dart';

/// Gives pages their services, so tests can swap in fakes.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.auth,
    required this.products,
    required this.orders,
    this.reports = const ReportSaver(),
    required super.child,
  });

  final AuthService auth;
  final ProductService products;
  final OrderService orders;
  final ReportSaver reports;

  static AppServices of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppServices>()!;

  @override
  bool updateShouldNotify(AppServices oldWidget) => false;
}
