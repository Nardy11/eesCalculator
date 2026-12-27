import 'package:ees_calculator/Back%20End/Reports/docx_report.dart';
import 'package:ees_calculator/Back%20End/Reports/pdf_report.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';

/// Builds the report on this device and saves it. Nothing is uploaded.
class ReportSaver {
  const ReportSaver();

  Future<void> save(ReportData data, ReportFormat format) async {
    final bytes = await build(data, format);
    await FileSaver.instance.saveFile(
      name: data.fileName,
      bytes: bytes,
      ext: format.extension,
      mimeType: switch (format) {
        ReportFormat.pdf => MimeType.pdf,
        ReportFormat.word => MimeType.microsoftWord,
      },
    );
  }

  Future<Uint8List> build(ReportData data, ReportFormat format) async {
    final logo =
        (await rootBundle.load('assets/logo.png')).buffer.asUint8List();
    return switch (format) {
      ReportFormat.pdf => await buildPdfReport(
          data,
          regularFont: await _font('Regular'),
          boldFont: await _font('Bold'),
          logo: logo,
        ),
      ReportFormat.word => buildDocxReport(data, logo: logo),
    };
  }

  Future<ByteData> _font(String weight) =>
      rootBundle.load('assets/fonts/IBMPlexSansArabic-$weight.ttf');
}
