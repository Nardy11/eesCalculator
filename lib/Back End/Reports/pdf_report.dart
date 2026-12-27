import 'dart:typed_data';

import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/config/company_info.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _navy = PdfColor.fromInt(0xFF0F1B3D);
const _blue = PdfColor.fromInt(0xFF2B4FA3);
const _orange = PdfColor.fromInt(0xFFF39A1E);
const _stripe = PdfColor.fromInt(0xFFF3F6FB);
const _line = PdfColor.fromInt(0xFFD5DDEB);
const _muted = PdfColor.fromInt(0xFF55617E);

/// Lays out [data] as an A4 PDF.
Future<Uint8List> buildPdfReport(
  ReportData data, {
  required ByteData regularFont,
  required ByteData boldFont,
  required Uint8List logo,
}) {
  final document = pw.Document(
    title: data.title,
    author: CompanyInfo.name,
    creator: CompanyInfo.name,
  );
  final logoImage = pw.MemoryImage(logo);
  final format = data.landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

  document.addPage(
    pw.MultiPage(
      maxPages: 500,
      pageTheme: pw.PageTheme(
        pageFormat: format,
        margin: const pw.EdgeInsets.fromLTRB(28, 0, 28, 22),
        textDirection:
            data.language.isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        theme: pw.ThemeData.withFont(
          base: pw.Font.ttf(regularFont),
          bold: pw.Font.ttf(boldFont),
        ).copyWith(
          defaultTextStyle: pw.TextStyle(
            font: pw.Font.ttf(regularFont),
            fontBold: pw.Font.ttf(boldFont),
            fontSize: 9,
            // The Arabic font's space is narrow once letters stop joining.
            wordSpacing: 1.8,
            color: _navy,
          ),
        ),
      ),
      header: (context) => _header(context, data, logoImage, format.width),
      footer: (context) => inLanguage(data.language, () => _footer(context)),
      build: (context) => [
        _facts(data),
        pw.SizedBox(height: 12),
        _table(data),
        if (data.totals.isNotEmpty) ...[
          pw.SizedBox(height: 14),
          _totals(data),
        ],
        pw.SizedBox(height: 14),
        for (final note in data.notes.split('\n'))
          pw.Text(note,
              textDirection: _direction(note),
              textAlign: _start(data),
              style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
      ],
    ),
  );
  return document.save();
}

/// Full-width navy band. The lettering in the logo is white, so it needs it.
pw.Widget _header(pw.Context context, ReportData data, pw.ImageProvider logo,
    double pageWidth) {
  final first = context.pageNumber == 1;
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 14),
    child: pw.SizedBox(
      height: first ? 78 : 44,
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        children: [
          pw.Positioned(
            left: -28,
            top: 0,
            child: pw.Container(
              width: pageWidth,
              height: first ? 78 : 44,
              decoration: const pw.BoxDecoration(
                color: _navy,
                border:
                    pw.Border(bottom: pw.BorderSide(color: _orange, width: 3)),
              ),
              padding: const pw.EdgeInsets.symmetric(horizontal: 28),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(data.title,
                      style: pw.TextStyle(
                          fontSize: first ? 20 : 12,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white)),
                  pw.Image(logo, height: first ? 38 : 22),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

pw.Widget _footer(pw.Context context) {
  const style = pw.TextStyle(fontSize: 8, color: _muted);
  final details = [
    for (final (label, value) in CompanyInfo.details) '$label: $value',
  ];
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 10),
    padding: const pw.EdgeInsets.only(top: 6),
    decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line))),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
            tr('صفحة ${context.pageNumber} من ${context.pagesCount}',
                'Page ${context.pageNumber} of ${context.pagesCount}'),
            style: style),
        if (details.isNotEmpty)
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12),
              child: pw.Text(details.join('   '),
                  textAlign: pw.TextAlign.center, style: style),
            ),
          ),
        pw.Text(CompanyInfo.name,
            textDirection: pw.TextDirection.ltr, style: style),
      ],
    ),
  );
}

pw.Widget _facts(ReportData data) => pw.Wrap(
      spacing: 26,
      runSpacing: 8,
      children: [
        for (final fact in [...data.details, ...data.prices])
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(fact.label,
                  style: const pw.TextStyle(fontSize: 8, color: _muted)),
              pw.Text(fact.value,
                  textDirection: _direction(fact.value),
                  style: pw.TextStyle(
                      fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
            ],
          ),
      ],
    );

pw.Widget _table(ReportData data) {
  final count = data.columns.length;
  final size = count > 12 ? 7.0 : (count > 6 ? 8.0 : 9.5);

  pw.Widget cell(String text, ReportColumn column, {bool header = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: pw.Text(
          text,
          textDirection: _direction(text),
          textAlign: column.isText ? _start(data) : pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: header ? pw.FontWeight.bold : null,
            color: header ? PdfColors.white : _navy,
          ),
        ),
      );

  // The PDF library always lays tables out left to right, so in Arabic the
  // columns are reversed to put the first one on the right.
  final rtl = data.language.isRtl;
  int place(int column) => rtl ? count - 1 - column : column;
  List<pw.Widget> cells(List<String> texts, {bool header = false}) => [
        for (var i = 0; i < count; i++)
          cell(texts[place(i)], data.columns[place(i)], header: header),
      ];

  return pw.Table(
    border: const pw.TableBorder(
      horizontalInside: pw.BorderSide(color: _line, width: .5),
      bottom: pw.BorderSide(color: _line),
    ),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    columnWidths: {
      for (var i = 0; i < count; i++)
        place(i): pw.FlexColumnWidth(data.columns[i].width),
    },
    children: [
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _blue),
        children: cells([for (final c in data.columns) c.title], header: true),
      ),
      for (final (index, row) in data.rows.indexed)
        pw.TableRow(
          decoration:
              pw.BoxDecoration(color: index.isOdd ? _stripe : PdfColors.white),
          children: cells(row),
        ),
    ],
  );
}

pw.Widget _totals(ReportData data) => pw.Align(
      alignment: data.language.isRtl
          ? pw.Alignment.centerLeft
          : pw.Alignment.centerRight,
      child: pw.SizedBox(
        width: 270,
        child: pw.Column(
          children: [
            for (final total in data.totals)
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: total.emphasised ? _navy : null,
                  border: const pw.Border(
                      bottom: pw.BorderSide(color: _line, width: .5)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(total.label, style: _totalStyle(total)),
                    pw.Text(total.value, style: _totalStyle(total)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

pw.TextStyle _totalStyle(ReportValue total) => pw.TextStyle(
      fontSize: total.emphasised ? 12 : 9.5,
      fontWeight: total.emphasised ? pw.FontWeight.bold : null,
      color: total.emphasised ? PdfColors.white : _navy,
    );

pw.TextAlign _start(ReportData data) =>
    data.language.isRtl ? pw.TextAlign.right : pw.TextAlign.left;

/// Arabic letters are only joined in right-to-left text, so names typed in
/// Arabic need it in English reports too.
pw.TextDirection _direction(String text) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(text)
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;
