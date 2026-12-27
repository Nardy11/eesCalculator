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
        title: 'أسعار الخامات',
        subtitle: 'منتجات ${widget.metal.label}',
        metal: widget.metal,
        child: PageBody(
          maxWidth: 460,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('أسعار اليوم للكيلو',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const Text('تُستخدم في حساب كل الأسعار التالية.',
                    style: TextStyle(fontSize: 16, color: EesColors.muted)),
                const SizedBox(height: 22),
                LabelledField.number(
                  key: const Key('metalPrice'),
                  label: 'سعر ${widget.metal.label}',
                  controller: _metalPrice,
                  unit: 'جنيه للكيلو',
                  validator: numberRule(),
                ),
                const SizedBox(height: 18),
                LabelledField.number(
                  key: const Key('plasticPrice'),
                  label: 'سعر البلاستيك',
                  controller: _plasticPrice,
                  unit: 'جنيه للكيلو',
                  validator: numberRule(allowZero: true),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _openTable(),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _openTable,
                  style: boltButton,
                  child: const Text('عرض جدول الأسعار'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _openNewProduct,
                  child: const Text('إضافة منتج جديد'),
                ),
              ],
            ),
          ),
        ),
      );
}
