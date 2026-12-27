import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/export_sheet.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:ees_calculator/Front%20End/widgets/name_text.dart';
import 'package:flutter/material.dart';

/// Every saved product with its price at today's material prices.
class PriceTablePage extends StatefulWidget {
  const PriceTablePage({
    super.key,
    required this.metal,
    required this.metalPrice,
    required this.plasticPrice,
    required this.username,
  });

  final CableMetal metal;
  final double metalPrice;
  final double plasticPrice;
  final String username;

  @override
  State<PriceTablePage> createState() => _PriceTablePageState();
}

class _PriceTablePageState extends State<PriceTablePage> {
  final _search = TextEditingController();
  List<Products>? _products;
  bool _failed = false;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      final products = await AppServices.of(context)
          .products
          .getAllProducts()
          .timeout(const Duration(seconds: 25));
      if (mounted) setState(() => _products = products);
    } catch (e) {
      debugPrint('Loading products failed: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  List<Products> get _visible {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final p in _products ?? const <Products>[])
        if ((_showAll || p.metal == widget.metal) &&
            (query.isEmpty ||
                p.code.toLowerCase().contains(query) ||
                p.productDescription.toLowerCase().contains(query)))
          p,
    ];
  }

  CoilCost _cost(Products product) => CoilCost.ofProduct(
        product,
        metal: widget.metal,
        metalPrice: widget.metalPrice,
        plasticPrice: widget.plasticPrice,
      );

  void _export(List<Products> products) => showExportSheet(
        context,
        preparedBy: widget.username,
        isOrder: false,
        buildReport: (options) => ReportData.priceList(
          products: products,
          metal: widget.metal,
          metalPrice: widget.metalPrice,
          plasticPrice: widget.plasticPrice,
          options: options,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    final visible = _visible;
    final side = phone ? 16.0 : 24.0;
    return PageFrame(
      title: tr('أسعار منتجات ${widget.metal.label}',
          '${widget.metal.label} product prices'),
      subtitle: tr(
          '${widget.metal.label} ${formatNumber(widget.metalPrice)}، '
              'البلاستيك ${formatNumber(widget.plasticPrice)} ج.م',
          '${widget.metal.label} ${formatNumber(widget.metalPrice)}, '
              'plastic ${formatNumber(widget.plasticPrice)} EGP'),
      metal: widget.metal,
      child: Padding(
        padding: EdgeInsets.fromLTRB(side, phone ? 14 : 20, side, 0),
        child: Column(
          children: [
            _tools(phone, visible),
            const SizedBox(height: 12),
            Expanded(child: _content(phone, visible)),
          ],
        ),
      ),
    );
  }

  Widget _tools(bool phone, List<Products> visible) {
    final hasOthers =
        (_products ?? const []).any((p) => p.metal != widget.metal);
    final search = TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: tr('ابحث بالكود أو الوصف', 'Search by code or description'),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: tr('مسح البحث', 'Clear search'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(_search.clear),
              ),
      ),
    );
    final export = BusyButton(
      label: phone
          ? tr('تصدير', 'Export')
          : tr('تصدير PDF أو Word', 'Export PDF or Word'),
      icon: Icons.download,
      onPressed: visible.isEmpty ? null : () => _export(visible),
    );
    final all = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: _showAll,
          onChanged: (value) => setState(() => _showAll = value),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            tr('كل الأصناف، محسوبة كأنها من ${widget.metal.label}',
                'All products, priced as ${widget.metal.label.toLowerCase()}'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          phone ? Expanded(child: search) : SizedBox(width: 340, child: search),
          const SizedBox(width: 12),
          if (!phone) ...[
            Expanded(child: hasOthers ? all : const SizedBox()),
            const SizedBox(width: 12),
          ],
          export,
        ]),
        if (phone && hasOthers) all,
      ],
    );
  }

  Widget _content(bool phone, List<Products> visible) {
    if (_failed) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: tr('تعذر تحميل المنتجات', 'Could not load the products'),
        body: tr('تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
            'Check your internet connection and try again.'),
        actionLabel: tr('إعادة المحاولة', 'Try again'),
        onAction: _load,
      );
    }
    if (_products == null) return SkeletonRows(rowHeight: phone ? 86 : 44);
    if (visible.isEmpty) {
      return _search.text.trim().isEmpty
          ? EmptyState(
              icon: Icons.inventory_2_outlined,
              title: tr('لا توجد منتجات ${widget.metal.label} بعد',
                  'No ${widget.metal.label.toLowerCase()} products yet'),
              body: tr('ارجع إلى أسعار الخامات واختر «إضافة منتج جديد».',
                  'Go back to material prices and choose "Add a new product".'),
            )
          : EmptyState(
              icon: Icons.search_off,
              title: tr('لا توجد نتائج', 'No results'),
              body: tr('جرّب كودًا آخر أو جزءًا من الوصف.',
                  'Try another code or part of the description.'),
              actionLabel: tr('مسح البحث', 'Clear search'),
              onAction: () => setState(_search.clear),
            );
    }
    return phone
        ? ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: visible.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ProductCard(
              key: ValueKey(visible[i].id),
              product: visible[i],
              cost: _cost(visible[i]),
              metal: widget.metal,
            ),
          )
        : _ProductTable(products: visible, costOf: _cost, metal: widget.metal);
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    super.key,
    required this.product,
    required this.cost,
    required this.metal,
  });

  final Products product;
  final CoilCost cost;
  final CableMetal metal;

  @override
  Widget build(BuildContext context) => Material(
        color: EesColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: EesColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          title: NameText(product.productDescription,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    tr('${formatNumber(cost.coilPrice)} ج.م',
                        'EGP ${formatNumber(cost.coilPrice)}'),
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: EesColors.ink)),
                Text(
                    tr('بالفاتورة ${formatNumber(cost.coilPriceWithVat)} ج.م',
                        'With VAT EGP ${formatNumber(cost.coilPriceWithVat)}'),
                    style: TextStyle(fontSize: 14, color: EesColors.muted)),
              ],
            ),
          ),
          children: [
            const Divider(height: 14),
            for (final (label, value) in _details(metal, product, cost))
              ValueLine(label, value),
          ],
        ),
      );
}

/// Everything about a product except its prices, for the phone card.
List<(String, String)> _details(CableMetal metal, Products p, CoilCost c) => [
      (tr('كود', 'Code'), p.code),
      (
        tr('قطر السلك', 'Wire diameter'),
        tr('${formatCompact(p.wireDiameter)} مم',
            '${formatCompact(p.wireDiameter)} mm')
      ),
      (tr('عدد الأطراف', 'Number of ends'), '${p.numberOfEnds}'),
      (
        tr('عدد الأمتار', 'Length (m)'),
        tr('${formatCompact(p.numberOfMeters)} متر',
            '${formatCompact(p.numberOfMeters)} m')
      ),
      (tr('وزن ${metal.label}', '${metal.label} weight'), _kg(c.metalWeight)),
      (tr('وزن البلاستيك', 'Plastic weight'), _kg(p.plasticWeight)),
      (tr('وزن اللفة', 'Coil weight'), _kg(p.coilWeight)),
      (tr('تكلفة ${metal.label}', '${metal.label} cost'), _egp(c.metalCost)),
      (tr('تكلفة البلاستيك', 'Plastic cost'), _egp(c.plasticCost)),
      (tr('تكلفة الخامات', 'Material cost'), _egp(c.rawMaterialCost)),
      (
        tr('تكلفة الجدل للكيلو', 'Twisting cost per kg'),
        _egp(p.twistingCostPerKg)
      ),
      (tr('المصنعية', 'Manufacturing'), _egp(c.manufacturingCost)),
    ];

String _kg(double value) =>
    tr('${formatNumber(value)} كجم', '${formatNumber(value)} kg');
String _egp(double value) =>
    tr('${formatNumber(value)} ج.م', 'EGP ${formatNumber(value)}');

/// A table column. Each cell has a main line and a smaller one under it, which
/// fits all fifteen values without scrolling sideways.
class _Column {
  const _Column(this.title, this.subtitle, this.flex, this.main, this.small,
      {this.isText = false, this.strong = false});

  final String title;
  final String subtitle;
  final int flex;
  final String Function(Products product, CoilCost cost) main;
  final String Function(Products product, CoilCost cost) small;
  final bool isText;
  final bool strong;
}

List<_Column> _columns(CableMetal metal) => [
      _Column(tr('الصنف', 'Product'), tr('الكود', 'Code'), 25,
          (p, _) => p.productDescription, (p, _) => p.code,
          isText: true),
      _Column(
          tr('المواصفات', 'Specs'),
          tr('القطر، الطول', 'Diameter, length'),
          16,
          (p, _) => tr('${p.numberOfEnds} سلك', '${p.numberOfEnds} wires'),
          (p, _) => tr(
              '${formatCompact(p.wireDiameter)} مم، ${formatCompact(p.numberOfMeters)} متر',
              '${formatCompact(p.wireDiameter)} mm, ${formatCompact(p.numberOfMeters)} m')),
      _Column(metal.label, tr('التكلفة، الوزن', 'Cost, weight'), 15,
          (_, c) => formatNumber(c.metalCost), (_, c) => _kg(c.metalWeight)),
      _Column(
          tr('البلاستيك', 'Plastic'),
          tr('التكلفة، الوزن', 'Cost, weight'),
          14,
          (_, c) => formatNumber(c.plasticCost),
          (p, _) => _kg(p.plasticWeight)),
      _Column(
          tr('الخامات', 'Materials'),
          tr('التكلفة، وزن اللفة', 'Cost, coil weight'),
          15,
          (_, c) => formatNumber(c.rawMaterialCost),
          (p, _) => _kg(p.coilWeight)),
      _Column(
          tr('المصنعية', 'Manufacturing'),
          tr('التكلفة، سعر الجدل', 'Cost, twisting rate'),
          15,
          (_, c) => formatNumber(c.manufacturingCost),
          (p, _) => tr('${formatNumber(p.twistingCostPerKg)} للكيلو',
              '${formatNumber(p.twistingCostPerKg)} per kg')),
      _Column(tr('ثمن اللفة', 'Coil price'), tr('بالفاتورة', 'With VAT'), 17,
          (_, c) => _egp(c.coilPrice), (_, c) => _egp(c.coilPriceWithVat),
          strong: true),
    ];

/// The header stays in place while the rows scroll under it.
class _ProductTable extends StatelessWidget {
  const _ProductTable(
      {required this.products, required this.costOf, required this.metal});
  final List<Products> products;
  final CoilCost Function(Products) costOf;
  final CableMetal metal;

  @override
  Widget build(BuildContext context) {
    final columns = _columns(metal);
    final roomy = MediaQuery.sizeOf(context).width >= 1100;

    Widget cell(_Column column, Widget main, Widget small) => Expanded(
          flex: column.flex,
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: roomy ? 10 : 5, vertical: roomy ? 11 : 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: column.isText
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [main, small],
            ),
          ),
        );
    Widget text(_Column column, String value, TextStyle style) => column.isText
        ? NameText(value, style: style)
        : Text(value, textAlign: TextAlign.center, style: style);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            ColoredBox(
              color: EesColors.navyLight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in columns)
                    cell(
                      c,
                      text(
                          c,
                          c.title,
                          const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      text(
                          c,
                          c.subtitle,
                          const TextStyle(
                              fontSize: 12.5, color: EesColors.onNavy)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: products.length,
                itemBuilder: (_, i) {
                  final product = products[i];
                  final cost = costOf(product);
                  return ColoredBox(
                    color: i.isOdd ? EesColors.stripe : EesColors.card,
                    child: Row(
                      children: [
                        for (final c in columns)
                          cell(
                            c,
                            text(
                                c,
                                c.main(product, cost),
                                TextStyle(
                                    fontSize: c.strong
                                        ? (roomy ? 17 : 15)
                                        : (roomy ? 15 : 14),
                                    height: 1.4,
                                    color: EesColors.ink,
                                    fontWeight: c.strong
                                        ? FontWeight.w700
                                        : (c.isText
                                            ? FontWeight.w600
                                            : FontWeight.w500))),
                            text(
                                c,
                                c.small(product, cost),
                                TextStyle(
                                    fontSize: roomy ? 13.5 : 12.5,
                                    height: 1.5,
                                    color: EesColors.muted)),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
