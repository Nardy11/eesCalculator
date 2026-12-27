import 'package:ees_calculator/config/app_settings.dart';

/// Company details printed on every report.
///
/// Fill in the empty values to show them in the report footer. Empty values
/// are left out.
abstract final class CompanyInfo {
  static const String name = 'El Masria Electrical Solutions';

  static const String phone = '';
  static const String address = '';
  static const String email = '';
  static const String website = '';
  static const String taxNumber = '';

  /// Label and value of each detail that has been filled in.
  static List<(String, String)> get details => [
        (tr('هاتف', 'Phone'), phone),
        (tr('العنوان', 'Address'), address),
        (tr('البريد الإلكتروني', 'Email'), email),
        (tr('الموقع', 'Website'), website),
        (tr('الرقم الضريبي', 'Tax number'), taxNumber),
      ].where((detail) => detail.$2.isNotEmpty).toList();
}
