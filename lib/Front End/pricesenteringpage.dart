import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/order_templates.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/customerrequests.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Today's prices of all three materials, before a customer order.
class PricesEnteringPage extends StatefulWidget {
  const PricesEnteringPage({
    super.key,
    required this.metal,
    required this.username,
    this.templates = const [],
    this.onSaved,
  });
  final CableMetal metal;
  final String username;

  /// Old orders whose items the new order starts with, newest first.
  final List<Order> templates;

  /// Called every time the new order is saved.
  final VoidCallback? onSaved;

  @override
  State<PricesEnteringPage> createState() => _PricesEnteringPageState();
}

class _PricesEnteringPageState extends State<PricesEnteringPage> {
  late final _copper = _price((p) => p.copper);
  late final _aluminium = _price((p) => p.aluminium);
  late final _plastic = _price((p) => p.plastic);
  final _formKey = GlobalKey<FormState>();

  /// Starts with the price of the newest template, ready to be updated.
  TextEditingController _price(double Function(MaterialPrices) of) =>
      TextEditingController(
        text: widget.templates.isEmpty
            ? ''
            : formatPlain(of(widget.templates.first.prices)),
      );

  @override
  void dispose() {
    _copper.dispose();
    _aluminium.dispose();
    _plastic.dispose();
    super.dispose();
  }

  void _openOrder() {
    if (!_formKey.currentState!.validate()) return;
    // Back from the order should lead to the list of orders.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerRequestPage(
          metal: widget.metal,
          username: widget.username,
          lines: linesFromOrders(widget.templates),
          onSaved: widget.onSaved,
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
        subtitle: 'طلب جديد',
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
                Text(
                    widget.templates.isEmpty
                        ? 'اكتب 0 للخامة غير المستخدمة في هذا الطلب.'
                        : 'هذه أسعار آخر طلب محدد. حدّثها بأسعار اليوم.',
                    style:
                        const TextStyle(fontSize: 16, color: EesColors.muted)),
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
