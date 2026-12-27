/// Tries to sign in. Returns what went wrong, or null.
typedef SignIn = Future<String?> Function(String email, String password);

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

String? emailProblem(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'اكتب البريد الإلكتروني';
  return _emailPattern.hasMatch(text) ? null : 'البريد الإلكتروني غير صالح';
}

String? passwordProblem(String? value) =>
    (value ?? '').isEmpty ? 'اكتب كلمة السر' : null;
