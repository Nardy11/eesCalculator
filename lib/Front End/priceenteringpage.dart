import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/pricetablepage.dart';
import 'package:ees_calculator/Front%20End/productaddingpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Today's metal and plastic prices, before the product pages.
class PriceEnteringPage extends StatefulWidget {
  const PriceEnteringPage(
      {super.key, required this.metal, required this.username});
  final CableMetal metal;
  final String username;

  @override
  State<PriceEnteringPage> createState() => _PriceEnteringPageState();
}

class _PriceEnteringPageState extends State<PriceEnteringPage> {
  final _metalPrice = TextEditingController();
  final _plasticPrice = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _metalPrice.dispose();
    _plasticPrice.dispose();
    super.dispose();
  }

  void _open(Widget Function(double metal, double plastic) page) {
    if (!_formKey.currentState!.validate()) return;
    final metal = parseNumber(_metalPrice.text)!;
    final plastic = parseNumber(_plasticPrice.text)!;
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => page(metal, plastic)));
  }

  void _openTable() => _open((metal, plastic) => PriceTablePage(
        metal: widget.metal,
        username: widget.username,
        metalPrice: metal,
        plasticPrice: plastic,
      ));

  void _openNewProduct() => _open((metal, plastic) => ProductAddingPage(
        metal: widget.metal,
        metalPrice: metal,
        plasticPrice: plastic,
      ));

  @override
  Widget build(BuildContext context) => PageFrame(
        title: tr('أسعار الخامات', 'Material prices'),
        subtitle: tr(
            'منتجات ${widget.metal.label}', '${widget.metal.label} products'),
        metal: widget.metal,
        child: PageBody(
          maxWidth: 460,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr('أسعار اليوم للكيلو', 'Today\'s prices per kg'),
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w700)),
                Text(
                    tr('تُستخدم في حساب كل الأسعار التالية.',
                        'Used to calculate all the prices that follow.'),
                    style: TextStyle(fontSize: 16, color: EesColors.muted)),
                const SizedBox(height: 22),
                LabelledField.number(
                  key: const Key('metalPrice'),
                  label: tr('سعر ${widget.metal.label}',
                      '${widget.metal.label} price'),
                  controller: _metalPrice,
                  unit: tr('جنيه للكيلو', 'EGP per kg'),
                  validator: numberRule(),
                ),
                const SizedBox(height: 18),
                LabelledField.number(
                  key: const Key('plasticPrice'),
                  label: tr('سعر البلاستيك', 'Plastic price'),
                  controller: _plasticPrice,
                  unit: tr('جنيه للكيلو', 'EGP per kg'),
                  validator: numberRule(allowZero: true),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _openTable(),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _openTable,
                  style: boltButton,
                  child: Text(tr('عرض جدول الأسعار', 'Show the price table')),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _openNewProduct,
                  child: Text(tr('إضافة منتج جديد', 'Add a new product')),
                ),
              ],
            ),
          ),
        ),
      );
}
