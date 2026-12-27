import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Reports/report_saver.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'support/fakes.dart';

const _prices = MaterialPrices(copper: 485.5, aluminium: 142, plastic: 62);
const _lines = [
  OrderLine(
      code: 'A1',
      description: 'كابل <نحاس> & "4 × 16"\u0007',
      quantity: 250,
      copperWeight: .612,
      aluminiumWeight: 0,
      plasticWeight: .18),
  OrderLine(
      code: 'B7',
      description: 'كابل ألومنيوم',
      quantity: 1200,
      copperWeight: 0,
      aluminiumWeight: .405,
      plasticWeight: .22),
];

ReportOptions _options(ReportAudience audience,
        {ReportFormat format = ReportFormat.pdf,
        AppLanguage language = AppLanguage.arabic}) =>
    ReportOptions(
      format: format,
      language: language,
      audience: audience,
      preparedBy: 'أحمد',
      date: DateTime(2026, 1, 5, 9, 3, 7),
      customerName: 'شركة النور',
      marginPercent: 12,
      includeVat: true,
    );

ReportData _list(ReportAudience audience, int copies,
        {AppLanguage language = AppLanguage.arabic}) =>
    ReportData.priceList(
      products: [
        for (var i = 0; i < copies; i++)
          for (final d in sampleDocuments)
            Products.fromMap(d, d['code'] as String),
      ],
      metal: CableMetal.copper,
      metalPrice: 485.5,
      plasticPrice: 62,
      options: _options(audience, language: language),
    );

ReportData _order(ReportAudience audience,
        {AppLanguage language = AppLanguage.arabic}) =>
    ReportData.customerOrder(
        lines: _lines,
        prices: _prices,
        options: _options(audience, language: language));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a quotation adds up and hides every internal cost', () {
    final report = _order(ReportAudience.customer);
    expect([for (final r in report.rows) r.last], ['86,320.00', '95,628.00']);
    expect([for (final t in report.totals) t.value],
        ['181,948.00 ج.م', '25,472.72 ج.م', '207,420.72 ج.م']);
    final everything = [
      report.notes,
      for (final v in [...report.details, ...report.prices]) v.label + v.value,
      for (final c in report.columns) c.title,
      for (final r in report.rows) ...r,
    ].join('|');
    for (final secret in ['485.5', '142.00', '62.00', 'تكلفة', 'وزن', 'ربح']) {
      expect(everything, isNot(contains(secret)));
    }
  });

  test('a customer price list has no material prices or costs', () {
    final report = _list(ReportAudience.customer, 1);
    expect(report.prices, isEmpty);
    expect(report.columns, hasLength(5));
  });

  test('every row has one value per column', () {
    for (final audience in ReportAudience.values) {
      for (final report in [_list(audience, 1), _order(audience)]) {
        for (final row in report.rows) {
          expect(row, hasLength(report.columns.length));
        }
      }
    }
  });

  test('English reports have no Arabic labels', () async {
    final arabic = RegExp('[\u0600-\u06FF]');
    for (final audience in ReportAudience.values) {
      for (final report in [
        _list(audience, 1, language: AppLanguage.english),
        _order(audience, language: AppLanguage.english),
      ]) {
        final labels = [
          report.title,
          report.notes,
          for (final c in report.columns) c.title,
          for (final v in [
            ...report.details,
            ...report.prices,
            ...report.totals
          ])
            v.label,
          for (final v in [...report.prices, ...report.totals]) v.value,
        ];
        expect(labels.where(arabic.hasMatch), isEmpty);
        for (final format in ReportFormat.values) {
          expect(await const ReportSaver().build(report, format), isNotEmpty);
        }
        final word = await const ReportSaver().build(report, ReportFormat.word);
        final page = utf8.decode(ZipDecoder()
            .decodeBytes(word)
            .findFile('word/document.xml')!
            .readBytes()!);
        expect(page, isNot(contains('w:bidiVisual')));
      }
    }
  });

  test('PDF files are written, also over many pages', () async {
    for (final audience in ReportAudience.values) {
      for (final report in [_list(audience, 30), _order(audience)]) {
        final bytes = await const ReportSaver().build(report, ReportFormat.pdf);
        expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      }
    }
  });

  test('Word files hold valid XML with the logo and escaped text', () async {
    for (final audience in ReportAudience.values) {
      for (final report in [_list(audience, 3), _order(audience)]) {
        final bytes =
            await const ReportSaver().build(report, ReportFormat.word);
        final archive = ZipDecoder().decodeBytes(bytes);
        for (final file in archive.files) {
          if (file.name.endsWith('.xml') || file.name.endsWith('.rels')) {
            XmlDocument.parse(utf8.decode(file.readBytes()!));
          }
        }
        expect(archive.findFile('word/media/logo.png'), isNotNull);
      }
    }
  });
}
