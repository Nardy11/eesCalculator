import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';

enum ReportAudience {
  internal,
  customer;

  String get label => switch (this) {
        internal => tr('داخلي', 'Internal'),
        customer => tr('للعميل', 'For the customer'),
      };
}

enum ReportFormat {
  pdf('PDF', 'pdf'),
  word('Word', 'docx');

  const ReportFormat(this.label, this.extension);
  final String label;
  final String extension;
}

/// What the person chose in the export window.
class ReportOptions {
  ReportOptions({
    required this.format,
    required this.audience,
    required this.preparedBy,
    required this.date,
    this.language = AppLanguage.arabic,
    this.customerName = '',
    this.notes = '',
    this.marginPercent = 0,
    this.includeVat = false,
    String? reference,
  }) : reference = reference ?? orderReference(date);

  final ReportFormat format;
  final ReportAudience audience;
  final String preparedBy;
  final DateTime date;
  final AppLanguage language;

  /// The saved order's own reference, or one made from [date].
  final String reference;
  final String customerName;
  final String notes;

  /// Customer orders for customers only.
  final double marginPercent;
  final bool includeVat;
}

class ReportColumn {
  const ReportColumn(this.title, {this.width = 1, this.isText = false});

  final String title;

  /// Width relative to the other columns.
  final double width;

  /// Text starts at the edge, numbers are centred.
  final bool isText;
}

/// One labelled value, used for the details, the prices and the totals.
class ReportValue {
  const ReportValue(this.label, this.value, {this.emphasised = false});

  final String label;
  final String value;
  final bool emphasised;
}

/// A finished report. The PDF and Word writers only lay this out, so both
/// formats always show the same numbers.
class ReportData {
  const ReportData({
    required this.language,
    required this.title,
    required this.reference,
    required this.fileName,
    required this.details,
    required this.prices,
    required this.columns,
    required this.rows,
    required this.totals,
    required this.notes,
    required this.landscape,
  });

  final AppLanguage language;
  final String title;
  final String reference;

  /// Without the extension.
  final String fileName;
  final List<ReportValue> details;

  /// Material prices. Always empty on customer reports.
  final List<ReportValue> prices;
  final List<ReportColumn> columns;
  final List<List<String>> rows;
  final List<ReportValue> totals;
  final String notes;
  final bool landscape;

  factory ReportData.priceList({
    required List<Products> products,
    required CableMetal metal,
    required double metalPrice,
    required double plasticPrice,
    required ReportOptions options,
  }) =>
      inLanguage(
        options.language,
        () => _priceList(
          products: products,
          metal: metal,
          metalPrice: metalPrice,
          plasticPrice: plasticPrice,
          options: options,
        ),
      );

  static ReportData _priceList({
    required List<Products> products,
    required CableMetal metal,
    required double metalPrice,
    required double plasticPrice,
    required ReportOptions options,
  }) {
    final internal = options.audience == ReportAudience.internal;
    final rows = <List<String>>[];
    for (final p in products) {
      final cost = CoilCost.ofProduct(p,
          metal: metal, metalPrice: metalPrice, plasticPrice: plasticPrice);
      rows.add([
        p.code,
        p.productDescription,
        if (internal) ...[
          formatCompact(p.wireDiameter),
          '${p.numberOfEnds}',
        ],
        formatCompact(p.numberOfMeters),
        if (internal) ...[
          formatNumber(cost.metalWeight),
          formatNumber(p.coilWeight),
          formatNumber(p.plasticWeight),
          formatNumber(cost.metalCost),
          formatNumber(cost.plasticCost),
          formatNumber(cost.rawMaterialCost),
          formatNumber(p.twistingCostPerKg),
          formatNumber(cost.manufacturingCost),
        ],
        formatNumber(cost.coilPrice),
        formatNumber(cost.coilPriceWithVat),
      ]);
    }
    return ReportData(
      language: options.language,
      title: internal
          ? tr('تقرير تكلفة منتجات ${metal.label}',
              '${metal.label} product cost report')
          : tr('قائمة أسعار كابلات ${metal.label}',
              '${metal.label} cable price list'),
      reference: options.reference,
      fileName: _fileName('price-list-${metal.name}', options),
      details: _details(options),
      prices: internal
          ? [
              _perKg(
                  tr('سعر ${metal.label}', '${metal.label} price'), metalPrice),
              _perKg(tr('سعر البلاستيك', 'Plastic price'), plasticPrice),
            ]
          : const [],
      columns: [
        ReportColumn(tr('كود', 'Code'), width: 1.1, isText: true),
        ReportColumn(tr('وصف الصنف', 'Description'),
            width: internal ? 2.8 : 4, isText: true),
        if (internal) ...[
          ReportColumn(tr('قطر السلك (مم)', 'Wire diameter (mm)'), width: .9),
          ReportColumn(tr('عدد الأطراف', 'Number of ends'), width: .9),
        ],
        ReportColumn(tr('عدد الأمتار', 'Length (m)'), width: 1),
        if (internal) ...[
          ReportColumn(
              tr('وزن ${metal.label} (كجم)', '${metal.label} weight (kg)'),
              width: 1.15),
          ReportColumn(tr('وزن اللفة (كجم)', 'Coil weight (kg)'), width: 1),
          ReportColumn(tr('وزن البلاستيك (كجم)', 'Plastic weight (kg)'),
              width: 1.1),
          ReportColumn(tr('تكلفة ${metal.label}', '${metal.label} cost'),
              width: 1.25),
          ReportColumn(tr('تكلفة البلاستيك', 'Plastic cost'), width: 1.15),
          ReportColumn(tr('تكلفة الخامات', 'Material cost'), width: 1.25),
          ReportColumn(tr('الجدل للكيلو', 'Twisting per kg'), width: .95),
          ReportColumn(tr('المصنعية', 'Manufacturing'), width: 1.4),
        ],
        ReportColumn(tr('ثمن اللفة', 'Coil price'), width: 1.3),
        ReportColumn(tr('ثمن اللفة بالفاتورة', 'Coil price with VAT'),
            width: 1.35),
      ],
      rows: rows,
      totals: const [],
      notes: _joinNotes(
          tr('الأسعار بالجنيه المصري. ثمن اللفة بالفاتورة يشمل ضريبة القيمة المضافة 14%.',
              'Prices are in Egyptian pounds. The coil price with VAT includes 14% VAT.'),
          options.notes),
      landscape: internal,
    );
  }

  factory ReportData.customerOrder({
    required List<OrderLine> lines,
    required MaterialPrices prices,
    required ReportOptions options,
  }) =>
      inLanguage(
        options.language,
        () => options.audience == ReportAudience.internal
            ? _orderCost(lines, prices, options)
            : _quotation(lines, prices, options),
      );

  static ReportData _orderCost(
      List<OrderLine> lines, MaterialPrices prices, ReportOptions options) {
    final totals = OrderTotals.of(lines, prices);
    return ReportData(
      language: options.language,
      title: tr('تقرير تكلفة طلب عميل', 'Customer order cost report'),
      reference: options.reference,
      fileName: _fileName('order-cost', options),
      details: _details(options),
      prices: [
        _perKg(tr('سعر النحاس', 'Copper price'), prices.copper),
        _perKg(tr('سعر الألومنيوم', 'Aluminium price'), prices.aluminium),
        _perKg(tr('سعر البلاستيك', 'Plastic price'), prices.plastic),
      ],
      columns: [
        ReportColumn(tr('كود', 'Code'), width: 1.1, isText: true),
        ReportColumn(tr('وصف الصنف', 'Description'), width: 3, isText: true),
        ReportColumn(tr('الكمية', 'Quantity'), width: .9),
        ReportColumn(tr('وزن النحاس (كجم)', 'Copper weight (kg)'), width: 1.1),
        ReportColumn(tr('وزن الألومنيوم (كجم)', 'Aluminium weight (kg)'),
            width: 1.2),
        ReportColumn(tr('وزن البلاستيك (كجم)', 'Plastic weight (kg)'),
            width: 1.1),
        ReportColumn(tr('تكلفة النحاس', 'Copper cost'), width: 1.25),
        ReportColumn(tr('تكلفة الألومنيوم', 'Aluminium cost'), width: 1.25),
        ReportColumn(tr('تكلفة البلاستيك', 'Plastic cost'), width: 1.2),
        ReportColumn(tr('المصنعية', 'Manufacturing'), width: 1.4),
        ReportColumn(tr('الإجمالي', 'Total'), width: 1.4),
      ],
      rows: [
        for (final line in lines)
          [
            line.code,
            line.description,
            formatCompact(line.quantity),
            formatNumber(line.totalCopperWeight),
            formatNumber(line.totalAluminiumWeight),
            formatNumber(line.totalPlasticWeight),
            formatNumber(line.copperCost(prices)),
            formatNumber(line.aluminiumCost(prices)),
            formatNumber(line.plasticCost(prices)),
            formatNumber(line.totalManufacturingCost),
            formatNumber(line.cost(prices)),
          ],
      ],
      totals: [
        ReportValue(
            tr('إجمالي وزن النحاس', 'Total copper weight'),
            tr('${formatNumber(totals.copperWeight)} كجم',
                '${formatNumber(totals.copperWeight)} kg')),
        ReportValue(
            tr('إجمالي وزن الألومنيوم', 'Total aluminium weight'),
            tr('${formatNumber(totals.aluminiumWeight)} كجم',
                '${formatNumber(totals.aluminiumWeight)} kg')),
        ReportValue(
            tr('إجمالي وزن البلاستيك', 'Total plastic weight'),
            tr('${formatNumber(totals.plasticWeight)} كجم',
                '${formatNumber(totals.plasticWeight)} kg')),
        ReportValue(tr('إجمالي المصنعية', 'Total manufacturing'),
            _money(totals.manufacturingCost)),
        ReportValue(tr('تكلفة الطلب', 'Order cost'), _money(totals.cost),
            emphasised: true),
      ],
      notes: _joinNotes(
          tr('الأسعار بالجنيه المصري. الأوزان لإجمالي الكمية.',
              'Prices are in Egyptian pounds. Weights are for the full quantity.'),
          options.notes),
      landscape: true,
    );
  }

  static ReportData _quotation(
      List<OrderLine> lines, MaterialPrices prices, ReportOptions options) {
    final margin = options.marginPercent;
    // Adds up the rounded lines, so the printed column matches the total.
    final subtotal = roundMoney(
        lines.fold(0.0, (sum, line) => sum + line.linePrice(prices, margin)));
    final vat = roundMoney(subtotal * vatRate);
    return ReportData(
      language: options.language,
      title: tr('عرض سعر', 'Quotation'),
      reference: options.reference,
      fileName: _fileName('quotation', options),
      details: _details(options),
      prices: const [],
      columns: [
        ReportColumn(tr('كود', 'Code'), width: 1.1, isText: true),
        ReportColumn(tr('وصف الصنف', 'Description'), width: 4, isText: true),
        ReportColumn(tr('الكمية', 'Quantity'), width: 1),
        ReportColumn(tr('سعر الوحدة', 'Unit price'), width: 1.4),
        ReportColumn(tr('الإجمالي', 'Total'), width: 1.6),
      ],
      rows: [
        for (final line in lines)
          [
            line.code,
            line.description,
            formatCompact(line.quantity),
            formatNumber(line.unitPrice(prices, margin)),
            formatNumber(line.linePrice(prices, margin)),
          ],
      ],
      totals: options.includeVat
          ? [
              ReportValue(
                  tr('الإجمالي قبل الضريبة', 'Subtotal'), _money(subtotal)),
              ReportValue(
                  tr('ضريبة القيمة المضافة 14%', 'VAT 14%'), _money(vat)),
              ReportValue(tr('الإجمالي', 'Total'), _money(subtotal + vat),
                  emphasised: true),
            ]
          : [
              ReportValue(tr('الإجمالي', 'Total'), _money(subtotal),
                  emphasised: true)
            ],
      notes: _joinNotes(
          options.includeVat
              ? tr('الأسعار بالجنيه المصري.', 'Prices are in Egyptian pounds.')
              : tr('الأسعار بالجنيه المصري ولا تشمل ضريبة القيمة المضافة.',
                  'Prices are in Egyptian pounds and do not include VAT.'),
          options.notes),
      landscape: false,
    );
  }

  static List<ReportValue> _details(ReportOptions options) => [
        ReportValue(tr('التاريخ', 'Date'), _date(options.date)),
        ReportValue(tr('رقم المرجع', 'Reference'), options.reference),
        if (options.customerName.trim().isNotEmpty)
          ReportValue(tr('العميل', 'Customer'), options.customerName.trim()),
        if (options.preparedBy.trim().isNotEmpty)
          ReportValue(tr('أعده', 'Prepared by'), options.preparedBy.trim()),
      ];

  static ReportValue _perKg(String label, double price) => ReportValue(
      label,
      tr('${formatNumber(price)} ج.م للكيلو',
          'EGP ${formatNumber(price)} per kg'));

  static String _money(double value) =>
      tr('${formatNumber(value)} ج.م', 'EGP ${formatNumber(value)}');

  static String _joinNotes(String standard, String extra) =>
      extra.trim().isEmpty ? standard : '${extra.trim()}\n$standard';

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _date(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';

  static String _fileName(String kind, ReportOptions options) =>
      '${options.reference}-$kind'
      '${options.audience == ReportAudience.internal ? '-internal' : ''}';
}
