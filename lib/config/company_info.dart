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
        ('هاتف', phone),
        ('العنوان', address),
        ('البريد الإلكتروني', email),
        ('الموقع', website),
        ('الرقم الضريبي', taxNumber),
      ].where((detail) => detail.$2.isNotEmpty).toList();
}
