import 'package:ees_calculator/config/app_settings.dart';

/// Tries to sign in. Returns what went wrong, or null.
typedef SignIn = Future<String?> Function(String email, String password);

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

String? emailProblem(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return tr('اكتب البريد الإلكتروني', 'Enter your email');
  return _emailPattern.hasMatch(text)
      ? null
      : tr('البريد الإلكتروني غير صالح', 'This email is not valid');
}

String? passwordProblem(String? value) =>
    (value ?? '').isEmpty ? tr('اكتب كلمة السر', 'Enter your password') : null;
