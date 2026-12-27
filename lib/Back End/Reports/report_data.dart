import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';

enum ReportAudience {
  internal('داخلي'),
  customer('للعميل');

  const ReportAudience(this.label);
  final String label;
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

  /// Text is written right to left, numbers left to right.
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
      title: internal
          ? 'تقرير تكلفة منتجات ${metal.label}'
          : 'قائمة أسعار كابلات ${metal.label}',
      reference: options.reference,
      fileName: _fileName('price-list-${metal.name}', options),
      details: _details(options),
      prices: internal
          ? [
              _perKg('سعر ${metal.label}', metalPrice),
              _perKg('سعر البلاستيك', plasticPrice),
            ]
          : const [],
      columns: [
        const ReportColumn('كود', width: 1.1, isText: true),
        ReportColumn('وصف الصنف', width: internal ? 2.8 : 4, isText: true),
        if (internal) ...const [
          ReportColumn('قطر السلك (مم)', width: .9),
          ReportColumn('عدد الأطراف', width: .9),
        ],
        const ReportColumn('عدد الأمتار', width: 1),
        if (internal) ...[
          ReportColumn('وزن ${metal.label} (كجم)', width: 1.15),
          const ReportColumn('وزن اللفة (كجم)', width: 1),
          const ReportColumn('وزن البلاستيك (كجم)', width: 1.1),
          ReportColumn('تكلفة ${metal.label}', width: 1.25),
          const ReportColumn('تكلفة البلاستيك', width: 1.15),
          const ReportColumn('تكلفة الخامات', width: 1.25),
          const ReportColumn('الجدل للكيلو', width: .95),
          const ReportColumn('المصنعية', width: 1.1),
        ],
        const ReportColumn('ثمن اللفة', width: 1.3),
        const ReportColumn('ثمن اللفة بالفاتورة', width: 1.35),
      ],
      rows: rows,
      totals: const [],
      notes: _joinNotes(
          'الأسعار بالجنيه المصري. ثمن اللفة بالفاتورة يشمل ضريبة القيمة المضافة 14%.',
          options.notes),
      landscape: internal,
    );
  }

  factory ReportData.customerOrder({
    required List<OrderLine> lines,
    required MaterialPrices prices,
    required ReportOptions options,
  }) =>
      options.audience == ReportAudience.internal
          ? _orderCost(lines, prices, options)
          : _quotation(lines, prices, options);

  static ReportData _orderCost(
      List<OrderLine> lines, MaterialPrices prices, ReportOptions options) {
    final totals = OrderTotals.of(lines, prices);
    return ReportData(
      title: 'تقرير تكلفة طلب عميل',
      reference: options.reference,
      fileName: _fileName('order-cost', options),
      details: _details(options),
      prices: [
        _perKg('سعر النحاس', prices.copper),
        _perKg('سعر الألومنيوم', prices.aluminium),
        _perKg('سعر البلاستيك', prices.plastic),
      ],
      columns: const [
        ReportColumn('كود', width: 1.1, isText: true),
        ReportColumn('وصف الصنف', width: 3, isText: true),
        ReportColumn('الكمية', width: .9),
        ReportColumn('وزن النحاس (كجم)', width: 1.1),
        ReportColumn('وزن الألومنيوم (كجم)', width: 1.2),
        ReportColumn('وزن البلاستيك (كجم)', width: 1.1),
        ReportColumn('تكلفة النحاس', width: 1.25),
        ReportColumn('تكلفة الألومنيوم', width: 1.25),
        ReportColumn('تكلفة البلاستيك', width: 1.2),
        ReportColumn('المصنعية', width: 1.1),
        ReportColumn('الإجمالي', width: 1.4),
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
            'إجمالي وزن النحاس', '${formatNumber(totals.copperWeight)} كجم'),
        ReportValue('إجمالي وزن الألومنيوم',
            '${formatNumber(totals.aluminiumWeight)} كجم'),
        ReportValue('إجمالي وزن البلاستيك',
            '${formatNumber(totals.plasticWeight)} كجم'),
        ReportValue('إجمالي المصنعية', _money(totals.manufacturingCost)),
        ReportValue('تكلفة الطلب', _money(totals.cost), emphasised: true),
      ],
      notes: _joinNotes(
          'الأسعار بالجنيه المصري. الأوزان لإجمالي الكمية.', options.notes),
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
      title: 'عرض سعر',
      reference: options.reference,
      fileName: _fileName('quotation', options),
      details: _details(options),
      prices: const [],
      columns: const [
        ReportColumn('كود', width: 1.1, isText: true),
        ReportColumn('وصف الصنف', width: 4, isText: true),
        ReportColumn('الكمية', width: 1),
        ReportColumn('سعر الوحدة', width: 1.4),
        ReportColumn('الإجمالي', width: 1.6),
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
              ReportValue('الإجمالي قبل الضريبة', _money(subtotal)),
              ReportValue('ضريبة القيمة المضافة 14%', _money(vat)),
              ReportValue('الإجمالي', _money(subtotal + vat), emphasised: true),
            ]
          : [ReportValue('الإجمالي', _money(subtotal), emphasised: true)],
      notes: _joinNotes(
          options.includeVat
              ? 'الأسعار بالجنيه المصري.'
              : 'الأسعار بالجنيه المصري ولا تشمل ضريبة القيمة المضافة.',
          options.notes),
      landscape: false,
    );
  }

  static List<ReportValue> _details(ReportOptions options) => [
        ReportValue('التاريخ', _date(options.date)),
        ReportValue('رقم المرجع', options.reference),
        if (options.customerName.trim().isNotEmpty)
          ReportValue('العميل', options.customerName.trim()),
        if (options.preparedBy.trim().isNotEmpty)
          ReportValue('أعده', options.preparedBy.trim()),
      ];

  static ReportValue _perKg(String label, double price) =>
      ReportValue(label, '${formatNumber(price)} ج.م للكيلو');

  static String _money(double value) => '${formatNumber(value)} ج.م';

  static String _joinNotes(String standard, String extra) =>
      extra.trim().isEmpty ? standard : '${extra.trim()}\n$standard';

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _date(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';

  static String _fileName(String kind, ReportOptions options) =>
      '${options.reference}-$kind'
      '${options.audience == ReportAudience.internal ? '-internal' : ''}';
}
