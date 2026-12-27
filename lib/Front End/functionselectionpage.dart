import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/orderspage.dart';
import 'package:ees_calculator/Front%20End/priceenteringpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/choice_tile.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Choose between the product catalogue and a customer order.
class FunctionSelectionPage extends StatelessWidget {
  const FunctionSelectionPage(
      {super.key, required this.metal, required this.username});
  final CableMetal metal;
  final String username;

  @override
  Widget build(BuildContext context) => PageFrame(
        title: tr('كابلات ${metal.label}', '${metal.label} cables'),
        metal: metal,
        child: PageBody(
          maxWidth: 820,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('ماذا تريد أن تفعل؟', 'What do you want to do?'),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 22),
              ChoicePair(
                first: ChoiceTile(
                  art: const _Art(Icons.table_chart_outlined),
                  title: tr('المنتجات والأسعار', 'Products and prices'),
                  body: tr('اعرض أسعار اللفات أو أضف منتجًا جديدًا',
                      'See coil prices or add a new product'),
                  onTap: () => _open(context,
                      PriceEnteringPage(metal: metal, username: username)),
                ),
                second: ChoiceTile(
                  art: const _Art(Icons.request_quote_outlined),
                  title: tr('طلبات العملاء', 'Customer orders'),
                  body: tr('أنشئ طلبًا، أو افتح الطلبات المحفوظة',
                      'Create an order or open saved ones'),
                  onTap: () => _open(
                      context, OrdersPage(metal: metal, username: username)),
                ),
              ),
            ],
          ),
        ),
      );

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class _Art extends StatelessWidget {
  const _Art(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: EesColors.tint,
        child: Center(child: Icon(icon, size: 48, color: EesColors.accent)),
      );
}
