import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:flutter/material.dart';

/// Asks how the report should look, then saves it.
///
/// [isOrder] adds the profit margin and VAT choices to customer reports.
/// [orderDate] gives the report the reference number of that order.
Future<void> showExportSheet(
  BuildContext context, {
  required String preparedBy,
  required bool isOrder,
  String customerName = '',
  DateTime? orderDate,
  required ReportData Function(ReportOptions options) buildReport,
}) async {
  final sheet = _ExportSheet(
      preparedBy: preparedBy,
      isOrder: isOrder,
      customerName: customerName,
      orderDate: orderDate,
      buildReport: buildReport);
  final Future<String?> closed;
  if (isPhone(context)) {
    closed = showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: EesColors.card,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: sheet,
      ),
    );
  } else {
    closed = showDialog<String>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: EesColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SizedBox(width: 480, child: sheet),
      ),
    );
  }
  final savedAs = await closed;
  if (savedAs != null && context.mounted) {
    showMessage(
        context, tr('تم حفظ التقرير: $savedAs', 'Report saved: $savedAs'),
        kind: MessageKind.success);
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({
    required this.preparedBy,
    required this.isOrder,
    required this.customerName,
    required this.orderDate,
    required this.buildReport,
  });

  final String preparedBy;
  final bool isOrder;
  final String customerName;
  final DateTime? orderDate;
  final ReportData Function(ReportOptions options) buildReport;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  late final _customer = TextEditingController(text: widget.customerName);
  final _notes = TextEditingController();
  final _margin = TextEditingController(text: '0');
  final _formKey = GlobalKey<FormState>();
  var _format = ReportFormat.pdf;
  var _audience = ReportAudience.internal;
  var _language = AppSettings.instance.language;
  bool _includeVat = false;
  bool _busy = false;
  bool _failed = false;

  bool get _isQuotation =>
      widget.isOrder && _audience == ReportAudience.customer;

  @override
  void dispose() {
    _customer.dispose();
    _notes.dispose();
    _margin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    // Lets the progress indicator appear before the page gets busy.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;
    try {
      final report = widget.buildReport(ReportOptions(
        format: _format,
        audience: _audience,
        preparedBy: widget.preparedBy,
        date: DateTime.now(),
        language: _language,
        reference: switch (widget.orderDate) {
          final date? => orderReference(date),
          null => null,
        },
        customerName: _customer.text,
        notes: _notes.text,
        marginPercent: _isQuotation ? parseNumber(_margin.text) ?? 0 : 0,
        includeVat: _isQuotation && _includeVat,
      ));
      await AppServices.of(context).reports.save(report, _format);
      if (mounted) {
        Navigator.pop(context, '${report.fileName}.${_format.extension}');
      }
    } catch (e, stack) {
      debugPrint('Export failed: $e\n$stack');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, isPhone(context) ? 4 : 24, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('تصدير التقرير', 'Export report'),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              _choice(
                tr('نوع الملف', 'File type'),
                ReportFormat.values,
                _format,
                (f) => f.label,
                (f) => setState(() => _format = f),
              ),
              const SizedBox(height: 16),
              _choice(
                tr('لغة التقرير', 'Report language'),
                AppLanguage.values,
                _language,
                (l) => l.name,
                (l) => setState(() => _language = l),
              ),
              const SizedBox(height: 16),
              _choice(
                tr('لمن التقرير؟', 'Who is it for?'),
                ReportAudience.values,
                _audience,
                (a) => a.label,
                (a) => setState(() => _audience = a),
              ),
              const SizedBox(height: 6),
              Text(
                _audience == ReportAudience.internal
                    ? tr(
                        'يعرض الأوزان وتكلفة الخامات بالتفصيل. لا ترسله للعميل.',
                        'Shows weights and material costs in detail. Do not send it to customers.')
                    : tr('يعرض الأصناف والأسعار فقط، بدون تكلفة الخامات.',
                        'Shows items and prices only, without material costs.'),
                style: TextStyle(fontSize: 14, color: EesColors.muted),
              ),
              if (_isQuotation) ...[
                const SizedBox(height: 16),
                LabelledField.number(
                  key: const Key('margin'),
                  label: tr('نسبة الربح', 'Profit margin'),
                  controller: _margin,
                  unit: '%',
                  validator: numberRule(allowZero: true),
                  onChanged: (_) => setState(() {}),
                ),
                if ((parseNumber(_margin.text) ?? 0) == 0)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: EesColors.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                        tr('النسبة 0، لذلك سيظهر للعميل سعر التكلفة نفسه.',
                            'The margin is 0, so the customer will see your cost price.'),
                        style: const TextStyle(fontSize: 14)),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      tr('إضافة ضريبة القيمة المضافة 14%', 'Add 14% VAT'),
                      style: const TextStyle(fontSize: 16)),
                  value: _includeVat,
                  onChanged: (value) => setState(() => _includeVat = value),
                ),
              ] else
                const SizedBox(height: 16),
              LabelledField(
                key: const Key('customer'),
                label: tr('اسم العميل (اختياري)', 'Customer name (optional)'),
                controller: _customer,
              ),
              const SizedBox(height: 16),
              LabelledField(
                key: const Key('notes'),
                label: tr('ملاحظات (اختياري)', 'Notes (optional)'),
                controller: _notes,
                maxLines: 2,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
              ),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                      tr('تعذر إنشاء الملف. حاول مرة أخرى.',
                          'Could not create the file. Try again.'),
                      style: TextStyle(fontSize: 15, color: EesColors.error)),
                ),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(
                  child: BusyButton(
                    label: tr('حفظ ملف ${_format.label}',
                        'Save ${_format.label} file'),
                    icon: Icons.download,
                    busy: _busy,
                    onPressed: _save,
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: Text(tr('إلغاء', 'Cancel')),
                ),
              ]),
            ],
          ),
        ),
      );

  Widget _choice<T extends Object>(
    String label,
    List<T> options,
    T selected,
    String Function(T) name,
    ValueChanged<T> onChanged,
  ) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          SegmentedButton<T>(
            style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              selectedBackgroundColor: EesColors.blue,
              selectedForegroundColor: Colors.white,
              textStyle: const TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            segments: [
              for (final option in options)
                ButtonSegment(value: option, label: Text(name(option))),
            ],
            selected: {selected},
            onSelectionChanged: (values) => onChanged(values.first),
          ),
        ],
      );
}
