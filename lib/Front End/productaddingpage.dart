import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Saves a new product, showing its price while it is being typed.
class ProductAddingPage extends StatefulWidget {
  const ProductAddingPage({
    super.key,
    required this.metal,
    required this.metalPrice,
    required this.plasticPrice,
    this.closeAfterSaving = false,
  });

  final CableMetal metal;
  final double metalPrice;
  final double plasticPrice;

  /// Returns the saved product to the page before, instead of clearing the form.
  final bool closeAfterSaving;

  @override
  State<ProductAddingPage> createState() => _ProductAddingPageState();
}

class _ProductAddingPageState extends State<ProductAddingPage> {
  final _code = TextEditingController();
  final _description = TextEditingController();
  final _diameter = TextEditingController();
  final _ends = TextEditingController();
  final _metres = TextEditingController();
  final _plasticWeight = TextEditingController();
  final _coilWeight = TextEditingController();
  final _twistingCost = TextEditingController();
  var _formKey = GlobalKey<FormState>();
  bool _busy = false;

  List<TextEditingController> get _all => [
        _code,
        _description,
        _diameter,
        _ends,
        _metres,
        _plasticWeight,
        _coilWeight,
        _twistingCost,
      ];

  @override
  void dispose() {
    for (final controller in _all) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Fields that are still empty count as zero in the live price.
  CoilCost get _cost => CoilCost.calculate(
        metal: widget.metal,
        metres: parseNumber(_metres.text) ?? 0,
        ends: parseWholeNumber(_ends.text) ?? 0,
        diameter: parseNumber(_diameter.text) ?? 0,
        plasticWeight: parseNumber(_plasticWeight.text) ?? 0,
        twistingCostPerKg: parseNumber(_twistingCost.text) ?? 0,
        metalPrice: widget.metalPrice,
        plasticPrice: widget.plasticPrice,
      );

  double get _coilWeightOrSum =>
      parseNumber(_coilWeight.text) ??
      _cost.metalWeight + (parseNumber(_plasticWeight.text) ?? 0);

  Future<void> _save() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      showMessage(context,
          tr('راجع الحقول المظللة بالأحمر.', 'Check the fields marked in red.'),
          kind: MessageKind.error);
      return;
    }
    final service = AppServices.of(context).products;
    final cost = _cost;
    final code = _code.text.trim();
    final product = Products(
      id: code,
      code: code,
      productDescription: _description.text.trim(),
      wireDiameter: parseNumber(_diameter.text)!,
      numberOfEnds: parseWholeNumber(_ends.text)!,
      numberOfMeters: parseNumber(_metres.text)!,
      twistingCostPerKg: parseNumber(_twistingCost.text)!,
      coilWeight: _coilWeightOrSum,
      plasticWeight: parseNumber(_plasticWeight.text)!,
      plasticCost: cost.plasticCost,
      rawMaterialCost: cost.rawMaterialCost,
      manufacturingCost: cost.manufacturingCost,
      coilPrice: cost.coilPrice,
      coilPriceInvoice: cost.coilPriceWithVat,
      materialType: widget.metal.storedName,
      materialWeight: cost.metalWeight,
      materialCost: cost.metalCost,
    );

    setState(() => _busy = true);
    try {
      const limit = Duration(seconds: 20);
      final existing = await service.getProductById(code).timeout(limit);
      if (!mounted) return;
      if (existing != null) {
        setState(() => _busy = false);
        final replace = await confirm(
          context,
          title: tr('الكود $code مستخدم بالفعل', 'Code $code is already used'),
          body: tr(
              'المنتج الحالي: \u2068${existing.productDescription}\u2069 '
                  '(${existing.metal.label}). هل تريد استبداله؟',
              'Current product: \u2068${existing.productDescription}\u2069 '
                  '(${existing.metal.label}). Replace it?'),
          confirmLabel: tr('استبدال المنتج', 'Replace product'),
        );
        if (!replace || !mounted) return;
        setState(() => _busy = true);
      }
      await service.saveProduct(product).timeout(limit);
      if (!mounted) return;
      showMessage(context, tr('تم حفظ المنتج $code.', 'Saved product $code.'),
          kind: MessageKind.success);
      if (widget.closeAfterSaving) {
        Navigator.pop(context, product);
        return;
      }
      setState(() {
        for (final controller in _all) {
          controller.clear();
        }
        // A new form, so the cleared fields do not show as errors.
        _formKey = GlobalKey<FormState>();
      });
    } catch (e) {
      debugPrint('Saving a product failed: $e');
      if (mounted) {
        showMessage(
            context,
            tr('لم يتم تأكيد الحفظ. تحقق من الاتصال ثم حاول مرة أخرى.',
                'Saving was not confirmed. Check your connection and try again.'),
            kind: MessageKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 960;
    return PageFrame(
      title: tr('إضافة منتج جديد', 'Add a new product'),
      subtitle: widget.metal.label,
      metal: widget.metal,
      bottomBar: wide ? null : _bottomBar(),
      child: PageBody(
        maxWidth: wide ? 1040 : 620,
        child: Form(
          key: _formKey,
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _fields()),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _breakdown(),
                          const SizedBox(height: 16),
                          _saveButton(),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _fields(),
                    const SizedBox(height: 24),
                    _breakdown(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _saveButton() => BusyButton(
      label: tr('حفظ المنتج', 'Save product'), busy: _busy, onPressed: _save);

  Widget _fields() {
    void refresh(String _) => setState(() {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupTitle(tr('المنتج', 'Product')),
        _FieldRow(
          LabelledField(
            key: const Key('code'),
            label: tr('كود', 'Code'),
            controller: _code,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) {
                return tr('اكتب كود المنتج', 'Enter a product code');
              }
              // Limits of a Firestore document ID.
              if (text.contains('/') ||
                  text == '.' ||
                  text == '..' ||
                  text.startsWith('__')) {
                return tr('الكود لا يقبل / ولا يبدأ بـ __',
                    'The code cannot contain / or start with __');
              }
              return null;
            },
          ),
          LabelledField(
            key: const Key('description'),
            label: tr('وصف الصنف', 'Description'),
            controller: _description,
            validator: (value) => (value ?? '').trim().isEmpty
                ? tr('اكتب وصف الصنف', 'Enter a description')
                : null,
          ),
          secondFlex: 2,
        ),
        _GroupTitle(tr('الموصل', 'Conductor')),
        _FieldRow(
          LabelledField.number(
            key: const Key('diameter'),
            label: tr('قطر السلك', 'Wire diameter'),
            controller: _diameter,
            unit: tr('مم', 'mm'),
            validator: numberRule(),
            onChanged: refresh,
          ),
          LabelledField.number(
            key: const Key('ends'),
            label: tr('عدد الأطراف', 'Number of ends'),
            controller: _ends,
            unit: tr('سلك', 'wires'),
            validator: numberRule(whole: true),
            onChanged: refresh,
          ),
        ),
        LabelledField.number(
          key: const Key('metres'),
          label: tr('عدد الأمتار', 'Length (m)'),
          controller: _metres,
          unit: tr('متر', 'm'),
          helper: tr('اكتب الطول الفعلي، مثلًا 100 للفة طولها 100 متر.',
              'Enter the real length, for example 100 for a 100 m coil.'),
          validator: numberRule(),
          onChanged: refresh,
        ),
        const SizedBox(height: 16),
        _GroupTitle(tr('البلاستيك والتصنيع', 'Plastic and manufacturing')),
        _FieldRow(
          LabelledField.number(
            key: const Key('plasticWeight'),
            label: tr('وزن البلاستيك في اللفة', 'Plastic weight per coil'),
            controller: _plasticWeight,
            unit: tr('كجم', 'kg'),
            validator: numberRule(allowZero: true),
            onChanged: refresh,
          ),
          LabelledField.number(
            key: const Key('twistingCost'),
            label: tr('تكلفة الجدل للكيلو', 'Twisting cost per kg'),
            controller: _twistingCost,
            unit: tr('جنيه', 'EGP'),
            validator: numberRule(allowZero: true),
            onChanged: refresh,
          ),
        ),
        LabelledField.number(
          key: const Key('coilWeight'),
          label: tr('وزن اللفة (اختياري)', 'Coil weight (optional)'),
          controller: _coilWeight,
          unit: tr('كجم', 'kg'),
          helper: tr(
              'اتركه فارغًا ليُحسب من وزن ${widget.metal.label} والبلاستيك.',
              'Leave empty to add up the ${widget.metal.label.toLowerCase()} and plastic weights.'),
          validator: numberRule(optional: true),
          onChanged: refresh,
          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }

  Widget _breakdown() {
    final cost = _cost;
    String money(double value) =>
        tr('${formatNumber(value)} ج.م', 'EGP ${formatNumber(value)}');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: EesColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: EesColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('ثمن اللفة', 'Coil price'),
              style: TextStyle(fontSize: 15, color: EesColors.muted)),
          AnimatedNumber(cost.coilPrice,
              unit: tr('ج.م', 'EGP'),
              style: const TextStyle(
                  fontSize: 34, height: 1.3, fontWeight: FontWeight.w700)),
          ValueLine(tr('بالفاتورة (ضريبة 14%)', 'With VAT (14%)'),
              money(cost.coilPriceWithVat),
              strong: true),
          const Divider(height: 24),
          ValueLine(
              tr('سعر ${widget.metal.label} للكيلو',
                  '${widget.metal.label} price per kg'),
              money(widget.metalPrice)),
          ValueLine(tr('سعر البلاستيك للكيلو', 'Plastic price per kg'),
              money(widget.plasticPrice)),
          const Divider(height: 24),
          ValueLine(
              tr('وزن ${widget.metal.label}', '${widget.metal.label} weight'),
              tr('${formatNumber(cost.metalWeight)} كجم',
                  '${formatNumber(cost.metalWeight)} kg')),
          ValueLine(
              tr('وزن اللفة', 'Coil weight'),
              tr('${formatNumber(_coilWeightOrSum)} كجم',
                  '${formatNumber(_coilWeightOrSum)} kg')),
          ValueLine(
              tr('تكلفة ${widget.metal.label}', '${widget.metal.label} cost'),
              money(cost.metalCost)),
          ValueLine(
              tr('تكلفة البلاستيك', 'Plastic cost'), money(cost.plasticCost)),
          ValueLine(
              tr('المصنعية', 'Manufacturing'), money(cost.manufacturingCost)),
        ],
      ),
    );
  }

  Widget _bottomBar() => Material(
        color: EesColors.card,
        elevation: 12,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('ثمن اللفة', 'Coil price'),
                          style:
                              TextStyle(fontSize: 13, color: EesColors.muted)),
                      AnimatedNumber(_cost.coilPrice,
                          unit: tr('ج.م', 'EGP'),
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _saveButton(),
              ],
            ),
          ),
        ),
      );
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Semantics(
          header: true,
          child: Text(text,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: EesColors.accent)),
        ),
      );
}

/// Two fields beside each other, or stacked when there is no room.
class _FieldRow extends StatelessWidget {
  const _FieldRow(this.first, this.second, {this.secondFlex = 1});
  final Widget first;
  final Widget second;
  final int secondFlex;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth < 440
              ? Column(children: [first, const SizedBox(height: 16), second])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: first),
                    const SizedBox(width: 16),
                    Expanded(flex: secondFlex, child: second),
                  ],
                ),
        ),
      );
}
