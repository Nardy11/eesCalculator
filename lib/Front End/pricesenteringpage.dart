import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/customerrequests.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Today's prices of all three materials, before a customer order.
class PricesEnteringPage extends StatefulWidget {
  const PricesEnteringPage(
      {super.key, required this.metal, required this.username});
  final CableMetal metal;
  final String username;

  @override
  State<PricesEnteringPage> createState() => _PricesEnteringPageState();
}

class _PricesEnteringPageState extends State<PricesEnteringPage> {
  final _copper = TextEditingController();
  final _aluminium = TextEditingController();
  final _plastic = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _copper.dispose();
    _aluminium.dispose();
    _plastic.dispose();
    super.dispose();
  }

  void _openOrder() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerRequestPage(
          metal: widget.metal,
          username: widget.username,
          prices: MaterialPrices(
            copper: parseNumber(_copper.text)!,
            aluminium: parseNumber(_aluminium.text)!,
            plastic: parseNumber(_plastic.text)!,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'أسعار الخامات',
        subtitle: 'طلب عميل',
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
                const Text('اكتب 0 للخامة غير المستخدمة في هذا الطلب.',
                    style: TextStyle(fontSize: 16, color: EesColors.muted)),
                const SizedBox(height: 22),
                for (final (key, label, controller) in [
                  ('copperPrice', 'سعر النحاس', _copper),
                  ('aluminiumPrice', 'سعر الألومنيوم', _aluminium),
                  ('plasticPrice', 'سعر البلاستيك', _plastic),
                ]) ...[
                  LabelledField.number(
                    key: Key(key),
                    label: label,
                    controller: controller,
                    unit: 'جنيه للكيلو',
                    validator: numberRule(allowZero: true),
                    textInputAction: controller == _plastic
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onSubmitted:
                        controller == _plastic ? (_) => _openOrder() : null,
                  ),
                  const SizedBox(height: 18),
                ],
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _openOrder,
                  style: boltButton,
                  child: const Text('كتابة بنود الطلب'),
                ),
              ],
            ),
          ),
        ),
      );
}
