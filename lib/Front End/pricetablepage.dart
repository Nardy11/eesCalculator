import 'dart:math' as math;

import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/export_sheet.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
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
      title: 'أسعار منتجات ${widget.metal.label}',
      subtitle: '${widget.metal.label} ${formatNumber(widget.metalPrice)}، '
          'البلاستيك ${formatNumber(widget.plasticPrice)} ج.م',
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
        hintText: 'ابحث بالكود أو الوصف',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'مسح البحث',
                icon: const Icon(Icons.close),
                onPressed: () => setState(_search.clear),
              ),
      ),
    );
    final export = BusyButton(
      label: phone ? 'تصدير' : 'تصدير PDF أو Word',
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
            'كل الأصناف، محسوبة كأنها من ${widget.metal.label}',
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
        title: 'تعذر تحميل المنتجات',
        body: 'تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
        actionLabel: 'إعادة المحاولة',
        onAction: _load,
      );
    }
    if (_products == null) return SkeletonRows(rowHeight: phone ? 86 : 44);
    if (visible.isEmpty) {
      return _search.text.trim().isEmpty
          ? EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'لا توجد منتجات ${widget.metal.label} بعد',
              body: 'ارجع إلى أسعار الخامات واختر «إضافة منتج جديد».',
            )
          : EmptyState(
              icon: Icons.search_off,
              title: 'لا توجد نتائج',
              body: 'جرّب كودًا آخر أو جزءًا من الوصف.',
              actionLabel: 'مسح البحث',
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
          side: const BorderSide(color: EesColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          title: Text(product.productDescription,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${formatNumber(cost.coilPrice)} ج.م',
                    style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: EesColors.navy)),
                Text('بالفاتورة ${formatNumber(cost.coilPriceWithVat)} ج.م',
                    style:
                        const TextStyle(fontSize: 14, color: EesColors.muted)),
              ],
            ),
          ),
          children: [
            const Divider(height: 14),
            for (final column in _columns(metal))
              if (!column.onCard)
                ValueLine(column.title, column.value(product, cost)),
          ],
        ),
      );
}

class _Column {
  const _Column(this.title, this.width, this.value,
      {this.isText = false, this.strong = false, this.onCard = false});

  final String title;
  final double width;
  final String Function(Products product, CoilCost cost) value;
  final bool isText;
  final bool strong;

  /// Already in the visible part of the phone card.
  final bool onCard;
}

/// Prices come right after the description so they show without scrolling.
List<_Column> _columns(CableMetal metal) => [
      _Column('كود', 96, (p, _) => p.code, isText: true),
      _Column('وصف الصنف', 250, (p, _) => p.productDescription,
          isText: true, onCard: true),
      _Column('ثمن اللفة', 112, (_, c) => formatNumber(c.coilPrice),
          strong: true, onCard: true),
      _Column('ثمن اللفة بالفاتورة', 118,
          (_, c) => formatNumber(c.coilPriceWithVat),
          strong: true, onCard: true),
      _Column('قطر السلك (مم)', 84, (p, _) => formatCompact(p.wireDiameter)),
      _Column('عدد الأطراف', 78, (p, _) => '${p.numberOfEnds}'),
      _Column('عدد الأمتار', 84, (p, _) => formatCompact(p.numberOfMeters)),
      _Column('وزن ${metal.label} (كجم)', 96,
          (_, c) => formatNumber(c.metalWeight)),
      _Column(
          'وزن البلاستيك (كجم)', 96, (p, _) => formatNumber(p.plasticWeight)),
      _Column('وزن اللفة (كجم)', 88, (p, _) => formatNumber(p.coilWeight)),
      _Column('تكلفة ${metal.label}', 104, (_, c) => formatNumber(c.metalCost)),
      _Column('تكلفة البلاستيك', 100, (_, c) => formatNumber(c.plasticCost)),
      _Column('تكلفة الخامات', 104, (_, c) => formatNumber(c.rawMaterialCost)),
      _Column('تكلفة الجدل للكيلو', 96,
          (p, _) => formatNumber(p.twistingCostPerKg)),
      _Column('المصنعية', 100, (_, c) => formatNumber(c.manufacturingCost)),
    ];

/// The header stays in place while the rows scroll under it.
class _ProductTable extends StatefulWidget {
  const _ProductTable(
      {required this.products, required this.costOf, required this.metal});
  final List<Products> products;
  final CoilCost Function(Products) costOf;
  final CableMetal metal;

  @override
  State<_ProductTable> createState() => _ProductTableState();
}

class _ProductTableState extends State<_ProductTable> {
  final _sideways = ScrollController();

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columns(widget.metal);
    final natural = columns.fold(0.0, (sum, c) => sum + c.width);

    Widget row(String Function(_Column) text, {bool header = false}) => Row(
          children: [
            for (final column in columns)
              Expanded(
                flex: column.width.round(),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
                  child: Text(
                    text(column),
                    textAlign:
                        column.isText ? TextAlign.start : TextAlign.center,
                    style: TextStyle(
                      fontSize: header ? 13.5 : 14.5,
                      height: 1.35,
                      color: header ? Colors.white : EesColors.navy,
                      fontWeight: header || column.strong
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
          ],
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, box) => Scrollbar(
          controller: _sideways,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _sideways,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: math.max(natural, box.maxWidth),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      ColoredBox(
                        color: EesColors.navyLight,
                        child: row((c) => c.title, header: true),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: widget.products.length,
                          itemBuilder: (_, i) {
                            final product = widget.products[i];
                            final cost = widget.costOf(product);
                            return ColoredBox(
                              color:
                                  i.isOdd ? EesColors.surface : EesColors.card,
                              child: row((c) => c.value(product, cost)),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
