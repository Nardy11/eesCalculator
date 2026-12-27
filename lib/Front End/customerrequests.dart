import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/export_sheet.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// The cost of a customer order, line by line.
class CustomerRequestPage extends StatefulWidget {
  const CustomerRequestPage({
    super.key,
    required this.metal,
    required this.prices,
    required this.username,
  });

  final CableMetal metal;
  final MaterialPrices prices;
  final String username;

  @override
  State<CustomerRequestPage> createState() => _CustomerRequestPageState();
}

/// What has been typed in one line of the order.
class _LineInput {
  final code = TextEditingController();
  final description = TextEditingController();
  final quantity = TextEditingController();
  final copper = TextEditingController();
  final aluminium = TextEditingController();
  final plastic = TextEditingController();

  List<TextEditingController> get _all =>
      [code, description, quantity, copper, aluminium, plastic];

  bool get isBlank => _all.every((c) => c.text.trim().isEmpty);

  /// Anything not yet typed, or not a number, counts as zero.
  OrderLine get line => OrderLine(
        code: code.text.trim(),
        description: description.text.trim(),
        quantity: parseNumber(quantity.text) ?? 0,
        copperWeight: parseNumber(copper.text) ?? 0,
        aluminiumWeight: parseNumber(aluminium.text) ?? 0,
        plasticWeight: parseNumber(plastic.text) ?? 0,
      );

  /// The first thing that needs fixing, or null when the line is complete.
  String? get problem {
    for (final weight in [copper, aluminium, plastic]) {
      if (weight.text.trim().isNotEmpty && parseNumber(weight.text) == null) {
        return 'أحد الأوزان غير صحيح.';
      }
    }
    if (code.text.trim().isEmpty && description.text.trim().isEmpty) {
      return 'اكتب كود الصنف أو وصفه.';
    }
    if ((parseNumber(quantity.text) ?? 0) <= 0) {
      return 'اكتب كمية أكبر من صفر.';
    }
    final l = line;
    if (l.copperWeight + l.aluminiumWeight + l.plasticWeight <= 0) {
      return 'اكتب وزن خامة واحدة على الأقل.';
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
  final _lines = [_LineInput()];

  /// Deleted lines stay in memory until the page closes, so undo can work.
  final _deleted = <_LineInput>[];
  bool _showProblems = false;

  Iterable<_LineInput> get _used => _lines.where((l) => !l.isBlank);

  @override
  void dispose() {
    for (final line in [..._lines, ..._deleted]) {
      line.dispose();
    }
    super.dispose();
  }

  void _refresh([String? _]) => setState(() {});

  void _add() => setState(() => _lines.add(_LineInput()));

  void _delete(_LineInput line) {
    final index = _lines.indexOf(line);
    final wasBlank = line.isBlank;
    setState(() {
      _lines.removeAt(index);
      _deleted.add(line);
      if (_lines.isEmpty) _lines.add(_LineInput());
    });
    if (wasBlank) return;
    showMessage(
      context,
      'تم حذف البند.',
      action: SnackBarAction(
        label: 'تراجع',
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

  void _export() {
    final used = _used.toList();
    if (used.isEmpty) {
      showMessage(context, 'اكتب بندًا واحدًا على الأقل قبل التصدير.',
          kind: MessageKind.error);
      return;
    }
    if (used.any((l) => l.problem != null)) {
      setState(() => _showProblems = true);
      showMessage(context, 'بعض البنود غير مكتملة. راجع الملاحظات بالأحمر.',
          kind: MessageKind.error);
      return;
    }
    final lines = [for (final l in used) l.line];
    showExportSheet(
      context,
      preparedBy: widget.username,
      isOrder: true,
      buildReport: (options) => ReportData.customerOrder(
          lines: lines, prices: widget.prices, options: options),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totals = OrderTotals.of(_used.map((l) => l.line), widget.prices);
    return PopScope(
      canPop: _used.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirm(
          context,
          title: 'الخروج من الطلب؟',
          body: 'الطلب غير محفوظ، وستفقد البنود التي كتبتها.',
          confirmLabel: 'الخروج بدون حفظ',
          cancelLabel: 'متابعة الكتابة',
        );
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: PageFrame(
        title: 'طلب عميل',
        subtitle: 'النحاس ${formatNumber(widget.prices.copper)}، '
            'الألومنيوم ${formatNumber(widget.prices.aluminium)}، '
            'البلاستيك ${formatNumber(widget.prices.plastic)} جنيه للكيلو',
        metal: widget.metal,
        bottomBar: _TotalsBar(totals: totals, onExport: _export),
        child: LayoutBuilder(
          builder: (context, box) {
            final table = box.maxWidth >= 1000;
            return ListView(
              padding: EdgeInsets.symmetric(
                  horizontal: isPhone(context) ? 16 : 24, vertical: 20),
              children: [
                Text(
                  'اكتب وزن كل خامة بالكيلو للوحدة الواحدة، والباقي يُحسب تلقائيًا.',
                  style: TextStyle(
                      fontSize: isPhone(context) ? 15 : 16,
                      color: EesColors.muted),
                ),
                Tooltip(
                  message: 'للمرجعية فقط، لا تدخل في الحساب',
                  child: Text(
                    'الكثافة جم/سم³: النحاس ${CableMetal.copper.density}، '
                    'الألومنيوم ${CableMetal.aluminium.density.toStringAsFixed(2)}، '
                    'البلاستيك ${plasticDensity.toStringAsFixed(2)}',
                    style:
                        const TextStyle(fontSize: 13, color: EesColors.muted),
                  ),
                ),
                const SizedBox(height: 14),
                if (table) const _TableHeader(),
                for (final (index, line) in _lines.indexed)
                  _LineEditor(
                    key: ObjectKey(line),
                    number: index + 1,
                    input: line,
                    prices: widget.prices,
                    asTableRow: table,
                    problem:
                        _showProblems && !line.isBlank ? line.problem : null,
                    onChanged: _refresh,
                    onDelete: () => _delete(line),
                  ),
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة بند'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Widths of the table columns, shared by the header and the rows.
const _flex = [10, 24, 9, 12, 12, 12, 13];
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
          for (final (i, title) in const [
            'كود',
            'وصف الصنف',
            'الكمية',
            'وزن النحاس (كجم)',
            'وزن الألومنيوم (كجم)',
            'وزن البلاستيك (كجم)',
            'إجمالي البند (ج.م)',
          ].indexed)
            Expanded(
              flex: _flex[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 14,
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
    final weights = [
      ('وزن النحاس', input.copper, line.copperCost(prices)),
      ('وزن الألومنيوم', input.aluminium, line.aluminiumCost(prices)),
      ('وزن البلاستيك', input.plastic, line.plasticCost(prices)),
    ];
    final delete = IconButton(
      onPressed: onDelete,
      tooltip: 'حذف البند $number',
      color: EesColors.muted,
      icon: const Icon(Icons.delete_outline),
    );
    final warning = problem == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 8, right: 6),
            child: Row(children: [
              const Icon(Icons.error_outline, size: 18, color: EesColors.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(problem!,
                    style:
                        const TextStyle(fontSize: 14, color: EesColors.error)),
              ),
            ]),
          );
    return asTableRow
        ? _tableRow(line, weights, delete, warning)
        : _card(line, weights, delete, warning);
  }

  Widget _tableRow(
    OrderLine line,
    List<(String, TextEditingController, double)> weights,
    Widget delete,
    Widget? warning,
  ) {
    Widget cell(int i, Widget child) => Expanded(
          flex: _flex[i],
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6), child: child),
        );
    Widget field(String label, TextEditingController controller,
            {bool number = true}) =>
        Semantics(
          label: '$label، البند ${this.number}',
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.next,
            textDirection: number ? TextDirection.ltr : null,
            textAlign: number ? TextAlign.center : TextAlign.start,
            keyboardType: number
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
            inputFormatters: number ? [numberInput] : null,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 10, vertical: 13)),
          ),
        );
    return Container(
      decoration: const BoxDecoration(
        color: EesColors.card,
        border: Border(bottom: BorderSide(color: EesColors.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          cell(0, field('كود', input.code, number: false)),
          cell(1, field('وصف الصنف', input.description, number: false)),
          cell(2, field('الكمية', input.quantity)),
          for (final (i, (label, controller, cost)) in weights.indexed)
            cell(
              3 + i,
              Column(children: [
                field(label, controller),
                const SizedBox(height: 4),
                Text('${formatNumber(cost)} ج.م',
                    style:
                        const TextStyle(fontSize: 13, color: EesColors.muted)),
              ]),
            ),
          cell(
            6,
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AnimatedNumber(line.cost(prices),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ),
          SizedBox(width: _deleteWidth, child: delete),
        ]),
        if (warning != null) warning,
      ]),
    );
  }

  Widget _card(
    OrderLine line,
    List<(String, TextEditingController, double)> weights,
    Widget delete,
    Widget? warning,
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
              Text('البند $number',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AnimatedNumber(line.cost(prices),
                      unit: 'ج.م',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: EesColors.blue)),
                ),
              ),
              delete,
            ]),
            const SizedBox(height: 4),
            LabelledField(
                label: 'وصف الصنف',
                controller: input.description,
                onChanged: onChanged),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: LabelledField(
                    label: 'كود', controller: input.code, onChanged: onChanged),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabelledField.number(
                    label: 'الكمية',
                    controller: input.quantity,
                    onChanged: onChanged),
              ),
            ]),
            for (final (label, controller, cost) in weights) ...[
              const SizedBox(height: 12),
              LabelledField.number(
                label: label,
                controller: controller,
                unit: 'كجم للوحدة',
                helper: cost > 0 ? 'التكلفة ${formatNumber(cost)} ج.م' : null,
                onChanged: onChanged,
              ),
            ],
            if (warning != null) warning,
          ],
        ),
      );
}

/// Always visible at the bottom. On narrow screens the breakdown opens on tap.
class _TotalsBar extends StatefulWidget {
  const _TotalsBar({required this.totals, required this.onExport});
  final OrderTotals totals;
  final VoidCallback onExport;

  @override
  State<_TotalsBar> createState() => _TotalsBarState();
}

class _TotalsBarState extends State<_TotalsBar> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.totals;
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final parts = [
      ('النحاس', t.copperWeight, t.copperCost),
      ('الألومنيوم', t.aluminiumWeight, t.aluminiumCost),
      ('البلاستيك', t.plasticWeight, t.plasticCost),
    ];
    final total = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('تكلفة الطلب',
            style: TextStyle(fontSize: 13, color: Color(0xFFC3CEE6))),
        AnimatedNumber(t.cost,
            unit: 'ج.م',
            style: TextStyle(
                fontSize: wide ? 26 : 21,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ],
    );
    final export = BusyButton(
      label: wide ? 'تصدير PDF أو Word' : 'تصدير',
      icon: Icons.download,
      onPressed: widget.onExport,
    );
    return Material(
      color: EesColors.navy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding:
              EdgeInsets.symmetric(horizontal: wide ? 24 : 16, vertical: 12),
          child: wide
              ? Row(children: [
                  for (final (name, weight, cost) in parts) ...[
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$name ${formatNumber(weight)} كجم',
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFFC3CEE6))),
                        Text('${formatNumber(cost)} ج.م',
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ],
                    ),
                    const SizedBox(width: 32),
                  ],
                  Expanded(child: total),
                  const SizedBox(width: 16),
                  export,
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
                              Expanded(
                                  child: Text('${formatNumber(weight)} كجم')),
                              Text('${formatNumber(cost)} ج.م'),
                            ]),
                          ),
                        ),
                      const Divider(color: EesColors.navyLight),
                    ],
                    Row(children: [
                      Expanded(child: total),
                      IconButton(
                        onPressed: () => setState(() => _open = !_open),
                        tooltip: _open ? 'إخفاء التفاصيل' : 'عرض التفاصيل',
                        color: Colors.white,
                        icon:
                            Icon(_open ? Icons.expand_more : Icons.expand_less),
                      ),
                      const SizedBox(width: 6),
                      export,
                    ]),
                  ],
                ),
        ),
      ),
    );
  }
}
