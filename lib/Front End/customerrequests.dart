import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/order_templates.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/orderspage.dart';
import 'package:ees_calculator/Front%20End/productaddingpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/export_sheet.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:ees_calculator/Front%20End/widgets/product_picker.dart';
import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/material.dart';

/// Writes a new customer order, or changes a saved one.
class CustomerRequestPage extends StatefulWidget {
  const CustomerRequestPage({
    super.key,
    required this.metal,
    required this.prices,
    required this.username,
    this.order,
    this.lines = const [],
    this.onSaved,
  });

  final CableMetal metal;
  final MaterialPrices prices;
  final String username;

  /// The saved order being changed. Null for a new one.
  final Order? order;

  /// What a new order starts with.
  final List<TemplateLine> lines;
  final VoidCallback? onSaved;

  @override
  State<CustomerRequestPage> createState() => _CustomerRequestPageState();
}

/// What has been typed in one line of the order.
class _LineInput {
  _LineInput() : pastQuantities = const [];

  _LineInput.from(TemplateLine template)
      : pastQuantities = template.pastQuantities {
    String fill(double value) => value == 0 ? '' : formatPlain(value);
    final line = template.line;
    code.text = line.code;
    description.text = line.description;
    quantity.text = fill(line.quantity);
    copper.text = fill(line.copperWeight);
    aluminium.text = fill(line.aluminiumWeight);
    plastic.text = fill(line.plasticWeight);
    manufacturing.text = fill(line.manufacturingCost);
  }

  final code = TextEditingController();
  final description = TextEditingController();
  final quantity = TextEditingController();
  final copper = TextEditingController();
  final aluminium = TextEditingController();
  final plastic = TextEditingController();
  final manufacturing = TextEditingController();

  /// Quantities from old orders to choose from.
  final List<double> pastQuantities;

  List<TextEditingController> get _all => [
        code,
        description,
        quantity,
        copper,
        aluminium,
        plastic,
        manufacturing,
      ];

  bool get isBlank => _all.every((c) => c.text.trim().isEmpty);
  bool get needsQuantity => !isBlank && (parseNumber(quantity.text) ?? 0) <= 0;
  String get key => productKey(line);
  String get typed => _all.map((c) => c.text).join('\u0001');

  /// Anything not yet typed, or not a number, counts as zero.
  OrderLine get line => OrderLine(
        code: code.text.trim(),
        description: description.text.trim(),
        quantity: parseNumber(quantity.text) ?? 0,
        copperWeight: parseNumber(copper.text) ?? 0,
        aluminiumWeight: parseNumber(aluminium.text) ?? 0,
        plasticWeight: parseNumber(plastic.text) ?? 0,
        manufacturingCost: parseNumber(manufacturing.text) ?? 0,
      );

  /// The first thing that needs fixing, or null when the line is complete.
  String? get problem {
    for (final number in [copper, aluminium, plastic, manufacturing]) {
      if (number.text.trim().isNotEmpty && parseNumber(number.text) == null) {
        return tr('أحد الأوزان أو المصنعية غير صحيح.',
            'One of the weights or the manufacturing cost is not a valid number.');
      }
    }
    if (code.text.trim().isEmpty && description.text.trim().isEmpty) {
      return tr('اكتب كود الصنف أو وصفه.', 'Enter a code or a description.');
    }
    if (needsQuantity) {
      return tr('اكتب كمية أكبر من صفر.', 'Enter a quantity above zero.');
    }
    final l = line;
    if (l.copperWeight + l.aluminiumWeight + l.plasticWeight <= 0) {
      return tr('اكتب وزن خامة واحدة على الأقل.',
          'Enter the weight of at least one material.');
    }
    return null;
  }

  void dispose() {
    for (final controller in _all) {
      controller.dispose();
    }
  }
}

class _CustomerRequestPageState extends State<CustomerRequestPage> {
  late final _customer =
      TextEditingController(text: widget.order?.customerName);
  late final _lines = [
    for (final line in widget.order?.lines ?? const <OrderLine>[])
      _LineInput.from(TemplateLine(line)),
    for (final line in widget.lines) _LineInput.from(line),
  ];
  late MaterialPrices _prices = widget.prices;
  late final DateTime _createdAt = widget.order?.createdAt ?? DateTime.now();

  /// Kept between attempts, so that trying again cannot save two orders.
  late final String _id =
      widget.order?.id ?? AppServices.of(context).orders.newId();

  /// Everything typed, as it was last saved.
  late String _saved = widget.order == null ? _nothing : _typed;

  /// Deleted lines stay in memory until the page closes, so undo can work.
  final _deleted = <_LineInput>[];
  bool _showProblems = false;
  bool _busy = false;

  static const _nothing = '';

  Iterable<_LineInput> get _used => _lines.where((l) => !l.isBlank);

  String get _typed {
    if (_customer.text.trim().isEmpty && _used.isEmpty) return _nothing;
    return [
      _customer.text.trim(),
      _prices.copper,
      _prices.aluminium,
      _prices.plastic,
      for (final line in _used) line.typed,
    ].join('\u0002');
  }

  @override
  void dispose() {
    _customer.dispose();
    for (final line in [..._lines, ..._deleted]) {
      line.dispose();
    }
    super.dispose();
  }

  void _refresh([String? _]) => setState(() {});

  /// Adds the lines whose product is not in the order yet.
  void _addLines(Iterable<TemplateLine> lines) {
    final present = {for (final line in _used) line.key};
    var added = 0, skipped = 0;
    setState(() {
      _deleted.addAll(_lines.where((l) => l.isBlank));
      _lines.removeWhere((l) => l.isBlank);
      for (final line in lines) {
        if (present.add(productKey(line.line))) {
          _lines.add(_LineInput.from(line));
          added++;
        } else {
          skipped++;
        }
      }
    });
    showMessage(
        context,
        skipped == 0
            ? tr('تمت إضافة $added إلى الطلب.', 'Added $added to the order.')
            : tr('تمت إضافة $added، و$skipped موجود بالفعل في الطلب.',
                'Added $added. $skipped already in the order.'));
  }

  Future<void> _addSavedProducts() async {
    final products = await pickProducts(context,
        alreadyAdded: {for (final line in _used) line.key});
    if (products == null || !mounted) return;
    _addLines([for (final p in products) TemplateLine(lineFromProduct(p))]);
  }

  Future<void> _addNewProduct() async {
    final metal = await showDialog<CableMetal>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('خامة المنتج الجديد', 'Material of the new product'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        children: [
          for (final metal in CableMetal.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, metal),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Text(metal.label, style: const TextStyle(fontSize: 17)),
            ),
        ],
      ),
    );
    if (metal == null || !mounted) return;
    final product = await Navigator.push<Products>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductAddingPage(
          metal: metal,
          metalPrice:
              metal == CableMetal.copper ? _prices.copper : _prices.aluminium,
          plasticPrice: _prices.plastic,
          closeAfterSaving: true,
        ),
      ),
    );
    if (product == null || !mounted) return;
    _addLines([TemplateLine(lineFromProduct(product))]);
  }

  Future<void> _addFromOrders() async {
    final orders = await Navigator.push<List<Order>>(
      context,
      MaterialPageRoute(
        builder: (_) => OrdersPage(
            metal: widget.metal, username: widget.username, picking: true),
      ),
    );
    if (orders == null || !mounted) return;
    _addLines(linesFromOrders(orders));
  }

  void _addByHand() => setState(() => _lines.add(_LineInput()));

  Future<void> _changePrices() async {
    final prices = await showDialog<MaterialPrices>(
      context: context,
      builder: (_) => _PricesDialog(prices: _prices),
    );
    if (prices != null && mounted) setState(() => _prices = prices);
  }

  void _delete(_LineInput line) {
    final index = _lines.indexOf(line);
    final wasBlank = line.isBlank;
    setState(() {
      _lines.removeAt(index);
      _deleted.add(line);
    });
    if (wasBlank) return;
    showMessage(
      context,
      tr('تم حذف البند.', 'Item deleted.'),
      action: SnackBarAction(
        label: tr('تراجع', 'Undo'),
        textColor: EesColors.bolt,
        onPressed: () {
          if (!mounted || !_deleted.contains(line)) return;
          setState(() {
            _deleted.remove(line);
            _lines.insert(index.clamp(0, _lines.length), line);
          });
        },
      ),
    );
  }

  /// The finished lines, or null after showing what is missing.
  List<OrderLine>? _completeLines() {
    final used = _used.toList();
    if (used.isEmpty) {
      showMessage(
          context, tr('أضف صنفًا واحدًا على الأقل.', 'Add at least one item.'),
          kind: MessageKind.error);
      return null;
    }
    if (used.any((l) => l.problem != null)) {
      setState(() => _showProblems = true);
      showMessage(
          context,
          tr('بعض البنود غير مكتملة. راجع الملاحظات بالأحمر.',
              'Some items are incomplete. Check the notes in red.'),
          kind: MessageKind.error);
      return null;
    }
    return [for (final l in used) l.line];
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_customer.text.trim().isEmpty) {
      setState(() => _showProblems = true);
      showMessage(
          context,
          tr('اكتب اسم العميل قبل الحفظ.',
              'Enter the customer name before saving.'),
          kind: MessageKind.error);
      return;
    }
    final lines = _completeLines();
    if (lines == null) return;
    final typed = _typed;
    setState(() => _busy = true);
    try {
      await AppServices.of(context)
          .orders
          .saveOrder(Order(
            id: _id,
            customerName: _customer.text.trim(),
            createdAt: _createdAt,
            createdBy: widget.order?.createdBy ?? widget.username,
            prices: _prices,
            lines: lines,
          ))
          .timeout(const Duration(seconds: 20));
      _saved = typed;
      widget.onSaved?.call();
      if (mounted) {
        showMessage(
            context,
            tr('تم حفظ طلب ${_customer.text.trim()}.',
                'Saved the order for ${_customer.text.trim()}.'),
            kind: MessageKind.success);
      }
    } catch (e) {
      debugPrint('Saving an order failed: $e');
      if (mounted) {
        showMessage(
            context,
            isPermissionProblem(e)
                ? tr(
                    'قواعد قاعدة البيانات لا تسمح بحفظ الطلبات. تواصل مع المسؤول.',
                    'The database rules do not allow saving orders. Contact your administrator.')
                : tr('لم يتم تأكيد الحفظ. تحقق من الاتصال ثم حاول مرة أخرى.',
                    'Saving was not confirmed. Check your connection and try again.'),
            kind: MessageKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _export() {
    final lines = _completeLines();
    if (lines == null) return;
    showExportSheet(
      context,
      preparedBy: widget.username,
      isOrder: true,
      customerName: _customer.text.trim(),
      orderDate: _createdAt,
      buildReport: (options) => ReportData.customerOrder(
          lines: lines, prices: _prices, options: options),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = OrderTotals.of(_used.map((l) => l.line), _prices);
    final changed = _typed != _saved;
    return PopScope(
      canPop: !changed,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirm(
          context,
          title: tr('الخروج من الطلب؟', 'Leave this order?'),
          body: tr('لم تحفظ آخر التعديلات، وستفقدها.',
              'Your latest changes are not saved and will be lost.'),
          confirmLabel: tr('الخروج بدون حفظ', 'Leave without saving'),
          cancelLabel: tr('متابعة الكتابة', 'Keep editing'),
        );
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: PageFrame(
        title: widget.order == null
            ? tr('طلب جديد', 'New order')
            : tr('تعديل طلب', 'Edit order'),
        subtitle: orderReference(_createdAt),
        metal: widget.metal,
        bottomBar: _TotalsBar(
          totals: totals,
          busy: _busy,
          onExport: _export,
          onSave: _save,
        ),
        child: LayoutBuilder(builder: (context, box) => _body(box.maxWidth)),
      ),
    );
  }

  Widget _body(double width) {
    final table = width >= 1000;
    final missing = _used.where((l) => l.needsQuantity).length;
    final customer = LabelledField(
      key: const Key('customer'),
      label: tr('اسم العميل', 'Customer name'),
      controller: _customer,
      onChanged: _refresh,
    );
    return ListView(
      padding: EdgeInsets.symmetric(
          horizontal: isPhone(context) ? 16 : 24, vertical: 18),
      children: [
        if (width >= 700)
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            SizedBox(width: 340, child: customer),
            const SizedBox(width: 20),
            Expanded(child: _pricesBox()),
          ])
        else ...[
          customer,
          const SizedBox(height: 12),
          _pricesBox(),
        ],
        if (_showProblems && _customer.text.trim().isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tr('اكتب اسم العميل', 'Enter the customer name'),
                style: TextStyle(fontSize: 14, color: EesColors.error)),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: _addSavedProducts,
              icon: const Icon(Icons.playlist_add),
              label: Text(tr('اختيار منتجات', 'Choose products')),
            ),
            OutlinedButton.icon(
              onPressed: _addNewProduct,
              icon: const Icon(Icons.add),
              label: Text(tr('منتج جديد', 'New product')),
            ),
            OutlinedButton.icon(
              onPressed: _addFromOrders,
              icon: const Icon(Icons.history),
              label: Text(tr('من طلبات سابقة', 'From old orders')),
            ),
            TextButton(
              onPressed: _addByHand,
              child: Text(tr('بند يدوي', 'Manual item')),
            ),
          ],
        ),
        if (missing > 0)
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EesColors.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
                tr('أصناف بدون كمية: $missing. اكتبها قبل حفظ الطلب.',
                    'Items without a quantity: $missing. Fill them in before saving.'),
                style: const TextStyle(fontSize: 15)),
          ),
        const SizedBox(height: 16),
        if (_lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(
              icon: Icons.playlist_add,
              title: tr('الطلب فارغ', 'This order is empty'),
              body: tr('أضف أصنافًا من منتجاتك المحفوظة أو من طلبات سابقة.',
                  'Add items from your saved products or from old orders.'),
            ),
          ),
        if (table && _lines.isNotEmpty) const _TableHeader(),
        for (final (index, line) in _lines.indexed)
          _LineEditor(
            key: ObjectKey(line),
            number: index + 1,
            input: line,
            prices: _prices,
            asTableRow: table,
            problem: _showProblems && !line.isBlank ? line.problem : null,
            onChanged: _refresh,
            onDelete: () => _delete(line),
          ),
      ],
    );
  }

  Widget _pricesBox() => Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
        decoration: BoxDecoration(
          color: EesColors.tint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Expanded(
            child: Text(
              tr(
                  'سعر الكيلو: النحاس ${formatNumber(_prices.copper)}، '
                      'الألومنيوم ${formatNumber(_prices.aluminium)}، '
                      'البلاستيك ${formatNumber(_prices.plastic)} ج.م',
                  'Price per kg: copper ${formatNumber(_prices.copper)}, '
                      'aluminium ${formatNumber(_prices.aluminium)}, '
                      'plastic ${formatNumber(_prices.plastic)} EGP'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          TextButton(
              onPressed: _changePrices,
              child: Text(tr('تعديل الأسعار', 'Edit prices'))),
        ]),
      );
}

class _PricesDialog extends StatefulWidget {
  const _PricesDialog({required this.prices});
  final MaterialPrices prices;

  @override
  State<_PricesDialog> createState() => _PricesDialogState();
}

class _PricesDialogState extends State<_PricesDialog> {
  late final _copper =
      TextEditingController(text: formatPlain(widget.prices.copper));
  late final _aluminium =
      TextEditingController(text: formatPlain(widget.prices.aluminium));
  late final _plastic =
      TextEditingController(text: formatPlain(widget.prices.plastic));
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _copper.dispose();
    _aluminium.dispose();
    _plastic.dispose();
    super.dispose();
  }

  void _done() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      MaterialPrices(
        copper: parseNumber(_copper.text)!,
        aluminium: parseNumber(_aluminium.text)!,
        plastic: parseNumber(_plastic.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(tr('أسعار الكيلو', 'Prices per kg'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 340,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (key, label, density, controller) in [
                  (
                    'editCopper',
                    tr('النحاس', 'Copper'),
                    CableMetal.copper.density,
                    _copper
                  ),
                  (
                    'editAluminium',
                    tr('الألومنيوم', 'Aluminium'),
                    CableMetal.aluminium.density,
                    _aluminium
                  ),
                  (
                    'editPlastic',
                    tr('البلاستيك', 'Plastic'),
                    plasticDensity,
                    _plastic
                  ),
                ]) ...[
                  LabelledField.number(
                    key: Key(key),
                    label: label,
                    controller: controller,
                    unit: tr('جنيه', 'EGP'),
                    helper: tr('الكثافة ${density.toStringAsFixed(2)} جم/سم³',
                        'Density ${density.toStringAsFixed(2)} g/cm³'),
                    validator: numberRule(allowZero: true),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: _done, child: Text(tr('تطبيق', 'Apply'))),
        ],
      );
}

/// Widths of the table columns, shared by the header and the rows.
const _flex = [9, 31, 10, 12, 12, 12, 12, 13];
const _deleteWidth = 48.0;

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: EesColors.navyLight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(children: [
          for (final (i, title) in [
            tr('كود', 'Code'),
            tr('وصف الصنف', 'Description'),
            tr('الكمية', 'Quantity'),
            tr('نحاس للوحدة (كجم)', 'Copper per unit (kg)'),
            tr('ألومنيوم للوحدة (كجم)', 'Aluminium per unit (kg)'),
            tr('بلاستيك للوحدة (كجم)', 'Plastic per unit (kg)'),
            tr('مصنعية للوحدة (ج.م)', 'Manufacturing per unit (EGP)'),
            tr('إجمالي البند (ج.م)', 'Item total (EGP)'),
          ].indexed)
            Expanded(
              flex: _flex[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
          const SizedBox(width: _deleteWidth),
        ]),
      );
}

class _LineEditor extends StatelessWidget {
  const _LineEditor({
    super.key,
    required this.number,
    required this.input,
    required this.prices,
    required this.asTableRow,
    required this.problem,
    required this.onChanged,
    required this.onDelete,
  });

  final int number;
  final _LineInput input;
  final MaterialPrices prices;
  final bool asTableRow;
  final String? problem;
  final ValueChanged<String> onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final line = input.line;
    final parts = [
      (
        tr('وزن النحاس', 'Copper weight'),
        input.copper,
        line.copperCost(prices)
      ),
      (
        tr('وزن الألومنيوم', 'Aluminium weight'),
        input.aluminium,
        line.aluminiumCost(prices)
      ),
      (
        tr('وزن البلاستيك', 'Plastic weight'),
        input.plastic,
        line.plasticCost(prices)
      ),
      (
        tr('المصنعية', 'Manufacturing'),
        input.manufacturing,
        line.totalManufacturingCost
      ),
    ];
    final delete = IconButton(
      onPressed: onDelete,
      tooltip: tr('حذف البند $number', 'Delete item $number'),
      color: EesColors.muted,
      icon: const Icon(Icons.delete_outline),
    );
    final notes = [
      if (input.pastQuantities.isNotEmpty && input.needsQuantity)
        _PastQuantities(
          quantities: input.pastQuantities,
          onChosen: (quantity) {
            input.quantity.text = formatPlain(quantity);
            onChanged(input.quantity.text);
          },
        ),
      if (problem != null)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 8, start: 6),
          child: Row(children: [
            Icon(Icons.error_outline, size: 18, color: EesColors.error),
            const SizedBox(width: 6),
            Expanded(
              child: Text(problem!,
                  style: TextStyle(fontSize: 14, color: EesColors.error)),
            ),
          ]),
        ),
    ];
    return asTableRow
        ? _tableRow(line, parts, delete, notes)
        : _card(line, parts, delete, notes);
  }

  Widget _tableRow(
    OrderLine line,
    List<(String, TextEditingController, double)> parts,
    Widget delete,
    List<Widget> notes,
  ) {
    Widget cell(int i, Widget child) => Expanded(
          flex: _flex[i],
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6), child: child),
        );
    final startSide =
        AppSettings.instance.language.isRtl ? TextAlign.right : TextAlign.left;
    Widget field(String label, TextEditingController controller,
            {bool isNumber = true, bool required = false}) =>
        Semantics(
          label: tr('$label، البند $number', '$label, item $number'),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.next,
            textDirection:
                isNumber ? TextDirection.ltr : directionOf(controller.text),
            textAlign: isNumber ? TextAlign.center : startSide,
            keyboardType: isNumber
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
            inputFormatters: isNumber ? [numberInput] : null,
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: required ? tr('مطلوبة', 'Required') : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: EesColors.card,
        border: Border(bottom: BorderSide(color: EesColors.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          cell(0, field(tr('كود', 'Code'), input.code, isNumber: false)),
          cell(
              1,
              field(tr('وصف الصنف', 'Description'), input.description,
                  isNumber: false)),
          cell(
              2,
              field(tr('الكمية', 'Quantity'), input.quantity,
                  required: input.needsQuantity)),
          for (final (i, (label, controller, cost)) in parts.indexed)
            cell(
              3 + i,
              Column(children: [
                field(label, controller),
                const SizedBox(height: 4),
                Text(
                    tr('${formatNumber(cost)} ج.م',
                        'EGP ${formatNumber(cost)}'),
                    style: TextStyle(fontSize: 13, color: EesColors.muted)),
              ]),
            ),
          cell(
            7,
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AnimatedNumber(line.cost(prices),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
          SizedBox(width: _deleteWidth, child: delete),
        ]),
        ...notes,
      ]),
    );
  }

  Widget _card(
    OrderLine line,
    List<(String, TextEditingController, double)> parts,
    Widget delete,
    List<Widget> notes,
  ) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        decoration: BoxDecoration(
          color: EesColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: problem == null ? EesColors.line : EesColors.error),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Text(tr('البند $number', 'Item $number'),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AnimatedNumber(line.cost(prices),
                      unit: tr('ج.م', 'EGP'),
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: EesColors.accent)),
                ),
              ),
              delete,
            ]),
            const SizedBox(height: 4),
            LabelledField(
                label: tr('وصف الصنف', 'Description'),
                controller: input.description,
                onChanged: onChanged),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: LabelledField(
                    label: tr('كود', 'Code'),
                    controller: input.code,
                    onChanged: onChanged),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabelledField.number(
                    label: tr('الكمية', 'Quantity'),
                    controller: input.quantity,
                    onChanged: onChanged),
              ),
            ]),
            ...notes,
            for (final (i, (label, controller, cost)) in parts.indexed) ...[
              const SizedBox(height: 12),
              LabelledField.number(
                label: label,
                controller: controller,
                unit: i == 3
                    ? tr('جنيه للوحدة', 'EGP per unit')
                    : tr('كجم للوحدة', 'kg per unit'),
                helper: cost > 0
                    ? tr('التكلفة ${formatNumber(cost)} ج.م',
                        'Cost: EGP ${formatNumber(cost)}')
                    : null,
                onChanged: onChanged,
              ),
            ],
          ],
        ),
      );
}

/// Offers the quantities of old orders when they do not agree.
class _PastQuantities extends StatelessWidget {
  const _PastQuantities({required this.quantities, required this.onChosen});
  final List<double> quantities;
  final ValueChanged<double> onChosen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(top: 8, start: 6),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tr('الكمية في الطلبات السابقة:', 'Quantity in old orders:'),
                style: TextStyle(fontSize: 14, color: EesColors.muted)),
            for (final quantity in quantities.toSet())
              ActionChip(
                label: Text(formatCompact(quantity)),
                tooltip: tr('استخدام الكمية ${formatCompact(quantity)}',
                    'Use quantity ${formatCompact(quantity)}'),
                backgroundColor: EesColors.tint,
                side: BorderSide(color: EesColors.fieldBorder),
                onPressed: () => onChosen(quantity),
              ),
          ],
        ),
      );
}

/// Always visible at the bottom. On narrow screens the breakdown opens on tap.
class _TotalsBar extends StatefulWidget {
  const _TotalsBar({
    required this.totals,
    required this.busy,
    required this.onExport,
    required this.onSave,
  });
  final OrderTotals totals;
  final bool busy;
  final VoidCallback onExport;
  final VoidCallback onSave;

  @override
  State<_TotalsBar> createState() => _TotalsBarState();
}

class _TotalsBarState extends State<_TotalsBar> {
  bool _open = false;

  static const _soft = EesColors.onNavy;

  @override
  Widget build(BuildContext context) {
    final t = widget.totals;
    final wide = MediaQuery.sizeOf(context).width >= 1200;
    final phone = isPhone(context);
    final parts = [
      (
        tr('النحاس', 'Copper'),
        tr('${formatNumber(t.copperWeight)} كجم',
            '${formatNumber(t.copperWeight)} kg'),
        t.copperCost
      ),
      (
        tr('الألومنيوم', 'Aluminium'),
        tr('${formatNumber(t.aluminiumWeight)} كجم',
            '${formatNumber(t.aluminiumWeight)} kg'),
        t.aluminiumCost
      ),
      (
        tr('البلاستيك', 'Plastic'),
        tr('${formatNumber(t.plasticWeight)} كجم',
            '${formatNumber(t.plasticWeight)} kg'),
        t.plasticCost
      ),
      (tr('المصنعية', 'Manufacturing'), '', t.manufacturingCost),
    ];
    final total = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('تكلفة الطلب', 'Order cost'),
            style: const TextStyle(fontSize: 13, color: _soft)),
        AnimatedNumber(t.cost,
            unit: tr('ج.م', 'EGP'),
            style: TextStyle(
                fontSize: wide ? 26 : 21,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ],
    );
    final buttons = [
      phone
          ? IconButton(
              onPressed: widget.onExport,
              tooltip: tr('تصدير PDF أو Word', 'Export PDF or Word'),
              color: Colors.white,
              icon: const Icon(Icons.download),
            )
          : OutlinedButton.icon(
              onPressed: widget.onExport,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF5A6CA3)),
              ),
              icon: const Icon(Icons.download),
              label: Text(tr('تصدير PDF أو Word', 'Export PDF or Word')),
            ),
      SizedBox(width: phone ? 4 : 12),
      BusyButton(
          label: tr('حفظ الطلب', 'Save order'),
          busy: widget.busy,
          onPressed: widget.onSave),
    ];
    return Material(
      color: EesColors.navy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding:
              EdgeInsets.symmetric(horizontal: phone ? 14 : 24, vertical: 12),
          child: wide
              ? Row(children: [
                  for (final (name, weight, cost) in parts) ...[
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$name $weight',
                            style: const TextStyle(fontSize: 13, color: _soft)),
                        Text(
                            tr('${formatNumber(cost)} ج.م',
                                'EGP ${formatNumber(cost)}'),
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ],
                    ),
                    const SizedBox(width: 26),
                  ],
                  Expanded(child: total),
                  const SizedBox(width: 16),
                  ...buttons,
                ])
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_open) ...[
                      for (final (name, weight, cost) in parts)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: DefaultTextStyle.merge(
                            style: const TextStyle(
                                fontSize: 15, color: Colors.white),
                            child: Row(children: [
                              Expanded(child: Text(name)),
                              Expanded(child: Text(weight)),
                              Text(tr('${formatNumber(cost)} ج.م',
                                  'EGP ${formatNumber(cost)}')),
                            ]),
                          ),
                        ),
                      const Divider(color: EesColors.navyLight),
                    ],
                    Row(children: [
                      Expanded(child: total),
                      IconButton(
                        onPressed: () => setState(() => _open = !_open),
                        tooltip: _open
                            ? tr('إخفاء التفاصيل', 'Hide details')
                            : tr('عرض التفاصيل', 'Show details'),
                        color: Colors.white,
                        icon:
                            Icon(_open ? Icons.expand_more : Icons.expand_less),
                      ),
                      ...buttons,
                    ]),
                  ],
                ),
        ),
      ),
    );
  }
}
