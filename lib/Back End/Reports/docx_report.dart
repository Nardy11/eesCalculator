import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/config/company_info.dart';

const _navy = '0F1B3D';
const _blue = '2B4FA3';
const _orange = 'F39A1E';
const _stripe = 'F3F6FB';
const _line = 'D5DDEB';
const _muted = '55617E';

const _namespaces =
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';

const _xmlHeader = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const _officeRels =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// The logo at 45 x 10.2 mm, in EMU (36,000 per mm).
const _logoDrawing =
    '<w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
    '<wp:extent cx="1620000" cy="367200"/>'
    '<wp:docPr id="1" name="Logo" descr="${CompanyInfo.name}"/>'
    '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
    '<pic:pic><pic:nvPicPr><pic:cNvPr id="1" name="logo.png"/><pic:cNvPicPr/></pic:nvPicPr>'
    '<pic:blipFill><a:blip r:embed="rId1"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
    '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="1620000" cy="367200"/></a:xfrm>'
    '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
    '</a:graphicData></a:graphic></wp:inline></w:drawing>';

/// Lays out [data] as an editable A4 Word document.
///
/// A .docx is a zip of XML files. Lengths are in twentieths of a point. In a
/// right-to-left paragraph, Word reads the alignment "left" as the starting
/// edge, which is the right side of the page.
Uint8List buildDocxReport(ReportData data, {required Uint8List logo}) =>
    inLanguage(data.language,
        () => _DocxWriter(data.language.isRtl).build(data, logo));

class _DocxWriter {
  const _DocxWriter(this.rtl);

  /// Lays the page out from right to left.
  final bool rtl;

  String get _bidi => rtl ? '<w:bidi/>' : '';

  Uint8List build(ReportData data, Uint8List logo) {
    final pageWidth = data.landscape ? 16838 : 11906;
    final pageHeight = data.landscape ? 11906 : 16838;
    const margin = 720;
    final width = pageWidth - margin * 2;

    final body = StringBuffer()
      ..write(_factsTable(data, width))
      ..write(_paragraph('', size: 8))
      ..write(_dataTable(data, width));
    if (data.totals.isNotEmpty) {
      body
        ..write(_paragraph('', size: 8))
        ..write(_totalsTable(data, width));
    }
    body.write(_paragraph('', size: 8));
    for (final note in data.notes.split('\n')) {
      body.write(_paragraph(note, size: 9, color: _muted));
    }
    body.write('<w:sectPr>'
        '<w:headerReference w:type="default" r:id="rId2"/>'
        '<w:footerReference w:type="default" r:id="rId3"/>'
        '<w:pgSz w:w="$pageWidth" w:h="$pageHeight"'
        '${data.landscape ? ' w:orient="landscape"' : ''}/>'
        '<w:pgMar w:top="1900" w:right="$margin" w:bottom="900" '
        'w:left="$margin" w:header="450" w:footer="400" w:gutter="0"/>'
        '$_bidi</w:sectPr>');

    final files = <String, List<int>>{
      '[Content_Types].xml': utf8.encode('$_xmlHeader'
          '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="png" ContentType="image/png"/>'
          '${_override('/word/document.xml', 'document.main')}'
          '${_override('/word/styles.xml', 'styles')}'
          '${_override('/word/header1.xml', 'header')}'
          '${_override('/word/footer1.xml', 'footer')}'
          '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
          '</Types>'),
      '_rels/.rels': utf8.encode(_relationships({
        'rId1': ('$_officeRels/officeDocument', 'word/document.xml'),
        'rId2': (
          'http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties',
          'docProps/core.xml'
        ),
      })),
      'docProps/core.xml': utf8.encode('$_xmlHeader'
          '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
          'xmlns:dc="http://purl.org/dc/elements/1.1/">'
          '<dc:title>${_escape(data.title)}</dc:title>'
          '<dc:creator>${_escape(CompanyInfo.name)}</dc:creator>'
          '</cp:coreProperties>'),
      'word/document.xml': utf8.encode('$_xmlHeader<w:document $_namespaces>'
          '<w:body>$body</w:body></w:document>'),
      'word/_rels/document.xml.rels': utf8.encode(_relationships({
        'rId1': ('$_officeRels/styles', 'styles.xml'),
        'rId2': ('$_officeRels/header', 'header1.xml'),
        'rId3': ('$_officeRels/footer', 'footer1.xml'),
      })),
      // Arial is on every computer with Word and has good Arabic letters.
      'word/styles.xml': utf8.encode('$_xmlHeader<w:styles $_namespaces>'
          '<w:docDefaults><w:rPrDefault><w:rPr>'
          '<w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial" w:eastAsia="Arial"/>'
          '<w:sz w:val="20"/><w:szCs w:val="20"/>'
          '<w:lang w:val="en-US" w:bidi="ar-EG"/>'
          '</w:rPr></w:rPrDefault><w:pPrDefault><w:pPr>'
          '<w:spacing w:after="0" w:line="240" w:lineRule="auto"/>'
          '</w:pPr></w:pPrDefault></w:docDefaults>'
          '<w:style w:type="paragraph" w:default="1" w:styleId="Normal">'
          '<w:name w:val="Normal"/></w:style></w:styles>'),
      'word/header1.xml': utf8.encode('$_xmlHeader<w:hdr $_namespaces>'
          '${_headerTable(data, width)}${_paragraph('', size: 4)}</w:hdr>'),
      'word/_rels/header1.xml.rels': utf8.encode(_relationships({
        'rId1': ('$_officeRels/image', 'media/logo.png'),
      })),
      'word/footer1.xml': utf8
          .encode('$_xmlHeader<w:ftr $_namespaces>${_footer(width)}</w:ftr>'),
      'word/media/logo.png': logo,
    };

    final archive = Archive();
    files.forEach(
        (name, bytes) => archive.addFile(ArchiveFile.bytes(name, bytes)));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  String _headerTable(ReportData data, int width) {
    final logoWidth = data.landscape ? 4200 : 3800;
    return _table(
      widths: [width - logoWidth, logoWidth],
      borders: '<w:bottom w:val="single" w:sz="24" w:color="$_orange"/>',
      rows: [
        '<w:tr><w:trPr><w:trHeight w:val="1000" w:hRule="atLeast"/></w:trPr>'
            '${_cell(_paragraph(data.title, size: 18, bold: true, color: 'FFFFFF'), width: width - logoWidth, fill: _navy, padding: 200)}'
            '${_cell('<w:p><w:pPr>$_bidi<w:jc w:val="right"/></w:pPr><w:r>$_logoDrawing</w:r></w:p>', width: logoWidth, fill: _navy, padding: 200)}'
            '</w:tr>',
      ],
    );
  }

  String _footer(int width) {
    String field(String code) =>
        '<w:r><w:rPr>${_runStyle(size: 8, color: _muted)}</w:rPr><w:fldChar w:fldCharType="begin"/></w:r>'
        '<w:r><w:rPr>${_runStyle(size: 8, color: _muted)}</w:rPr><w:instrText xml:space="preserve"> $code </w:instrText></w:r>'
        '<w:r><w:rPr>${_runStyle(size: 8, color: _muted)}</w:rPr><w:fldChar w:fldCharType="separate"/></w:r>'
        '<w:r><w:rPr>${_runStyle(size: 8, color: _muted)}</w:rPr><w:t>1</w:t></w:r>'
        '<w:r><w:rPr>${_runStyle(size: 8, color: _muted)}</w:rPr><w:fldChar w:fldCharType="end"/></w:r>';
    final details = [
      for (final (label, value) in CompanyInfo.details) '$label: $value',
    ];
    return '${details.isEmpty ? '' : _paragraph(details.join('   '), size: 8, color: _muted, align: 'center')}'
        '<w:p><w:pPr><w:pBdr><w:top w:val="single" w:sz="4" w:space="6" w:color="$_line"/></w:pBdr>'
        '<w:tabs><w:tab w:val="right" w:pos="$width"/></w:tabs>$_bidi</w:pPr>'
        '${_run(tr('صفحة ', 'Page '), size: 8, color: _muted)}${field('PAGE')}'
        '${_run(tr(' من ', ' of '), size: 8, color: _muted)}${field('NUMPAGES')}'
        '<w:r><w:tab/></w:r>${_run(CompanyInfo.name, size: 8, color: _muted)}</w:p>';
  }

  /// Details and prices, up to four across.
  String _factsTable(ReportData data, int width) {
    final facts = [...data.details, ...data.prices];
    final across = facts.length < 4 ? facts.length : 4;
    final column = width ~/ across;
    return _table(
      widths: List.filled(across, column),
      rows: [
        for (var start = 0; start < facts.length; start += across)
          '<w:tr>${[
            for (var i = start; i < start + across; i++)
              _cell(
                i < facts.length
                    ? _paragraph(facts[i].label, size: 8, color: _muted) +
                        _paragraph(facts[i].value,
                            size: 10.5, bold: true, color: _navy)
                    : _paragraph('', size: 8),
                width: column,
                padding: 0,
              ),
          ].join()}</w:tr>',
      ],
    );
  }

  String _dataTable(ReportData data, int width) {
    final columns = data.columns;
    final sum = columns.fold(0.0, (total, c) => total + c.width);
    final widths = [for (final c in columns) (width * c.width / sum).floor()];
    final size = columns.length > 12 ? 7.0 : (columns.length > 6 ? 8.0 : 9.5);

    String row(List<String> texts, {String? fill, bool header = false}) =>
        '<w:tr><w:trPr><w:cantSplit/>${header ? '<w:tblHeader/>' : ''}</w:trPr>${[
          for (final (i, text) in texts.indexed)
            _cell(
              _paragraph(
                text,
                size: size,
                bold: header,
                color: header ? 'FFFFFF' : _navy,
                align: columns[i].isText ? 'left' : 'center',
              ),
              width: widths[i],
              fill: fill,
              padding: 70,
            ),
        ].join()}</w:tr>';

    return _table(
      widths: widths,
      borders: '<w:bottom w:val="single" w:sz="6" w:color="$_line"/>'
          '<w:insideH w:val="single" w:sz="4" w:color="$_line"/>',
      rows: [
        row([for (final c in columns) c.title], fill: _blue, header: true),
        for (final (index, texts) in data.rows.indexed)
          row(texts, fill: index.isOdd ? _stripe : null),
      ],
    );
  }

  /// An empty first column pushes the totals to the left edge of the page.
  String _totalsTable(ReportData data, int width) {
    const labelWidth = 2900, valueWidth = 2700;
    final spacer = width - labelWidth - valueWidth;
    return _table(
      widths: [spacer, labelWidth, valueWidth],
      rows: [
        for (final total in data.totals)
          '<w:tr><w:trPr><w:cantSplit/></w:trPr>${[
            _cell(_paragraph('', size: 8), width: spacer, padding: 0),
            for (final (i, text) in [total.label, total.value].indexed)
              _cell(
                _paragraph(
                  text,
                  size: total.emphasised ? 12 : 9.5,
                  bold: total.emphasised,
                  color: total.emphasised ? 'FFFFFF' : _navy,
                  align: i == 0 ? 'left' : 'right',
                ),
                width: i == 0 ? labelWidth : valueWidth,
                fill: total.emphasised ? _navy : _stripe,
                padding: 110,
              ),
          ].join()}</w:tr>',
      ],
    );
  }

  String _table({
    required List<int> widths,
    required List<String> rows,
    String borders = '',
  }) =>
      '<w:tbl><w:tblPr>${rtl ? '<w:bidiVisual/>' : ''}'
      '<w:tblW w:w="${widths.fold(0, (a, b) => a + b)}" w:type="dxa"/>'
      '${borders.isEmpty ? '' : '<w:tblBorders>$borders</w:tblBorders>'}'
      '<w:tblLayout w:type="fixed"/></w:tblPr>'
      '<w:tblGrid>${widths.map((w) => '<w:gridCol w:w="$w"/>').join()}</w:tblGrid>'
      '${rows.join()}</w:tbl>';

  String _cell(String content,
          {required int width, String? fill, required int padding}) =>
      '<w:tc><w:tcPr><w:tcW w:w="$width" w:type="dxa"/>'
      '${fill == null ? '' : '<w:shd w:val="clear" w:color="auto" w:fill="$fill"/>'}'
      '<w:tcMar><w:top w:w="70" w:type="dxa"/><w:left w:w="$padding" w:type="dxa"/>'
      '<w:bottom w:w="70" w:type="dxa"/><w:right w:w="$padding" w:type="dxa"/></w:tcMar>'
      '<w:vAlign w:val="center"/></w:tcPr>$content</w:tc>';

  String _paragraph(
    String text, {
    required double size,
    bool bold = false,
    String color = _navy,
    String align = 'left',
  }) {
    // An Arabic name in an English report still reads from right to left, but
    // stays on the side where the column starts.
    final arabic = rtl || _hasArabic(text);
    final side = arabic == rtl
        ? align
        : switch (align) { 'left' => 'right', 'right' => 'left', _ => align };
    return '<w:p><w:pPr>${arabic ? '<w:bidi/>' : ''}<w:jc w:val="$side"/></w:pPr>'
        '${_run(text, size: size, bold: bold, color: color)}</w:p>';
  }

  String _run(
    String text, {
    required double size,
    bool bold = false,
    String color = _navy,
  }) =>
      '<w:r><w:rPr>${_runStyle(size: size, bold: bold, color: color, arabic: _hasArabic(text))}</w:rPr>'
      '<w:t xml:space="preserve">${_escape(text)}</w:t></w:r>';

  String _runStyle({
    required double size,
    required String color,
    bool bold = false,
    bool arabic = false,
  }) {
    final half = (size * 2).round();
    return '${bold ? '<w:b/><w:bCs/>' : ''}<w:color w:val="$color"/>'
        '<w:sz w:val="$half"/><w:szCs w:val="$half"/>${arabic ? '<w:rtl/>' : ''}';
  }
}

String _override(String part, String type) =>
    '<Override PartName="$part" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.$type+xml"/>';

String _relationships(Map<String, (String, String)> items) => '$_xmlHeader'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '${items.entries.map((e) => '<Relationship Id="${e.key}" Type="${e.value.$1}" Target="${e.value.$2}"/>').join()}'
    '</Relationships>';

/// Escapes markup and drops control characters, which would stop Word from
/// opening the file.
String _escape(String text) => const HtmlEscape(HtmlEscapeMode.element)
    .convert(text.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''));

bool _hasArabic(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text);
