import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/login_rules.dart';
import 'package:flutter/material.dart';

/// Used everywhere except the web.
class LoginForm extends StatefulWidget {
  const LoginForm({super.key, required this.onSubmit});
  final SignIn onSubmit;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _hidden = true;
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final problem = await widget.onSubmit(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabelledField(
                key: const Key('email'),
                label: tr('البريد الإلكتروني', 'Email'),
                controller: _email,
                hint: 'name@company.com',
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                validator: emailProblem,
              ),
              const SizedBox(height: 16),
              LabelledField(
                key: const Key('password'),
                label: tr('كلمة السر', 'Password'),
                controller: _password,
                textDirection: TextDirection.ltr,
                obscureText: _hidden,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _hidden = !_hidden),
                  tooltip: _hidden
                      ? tr('إظهار كلمة السر', 'Show password')
                      : tr('إخفاء كلمة السر', 'Hide password'),
                  icon: Icon(_hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                ),
                validator: passwordProblem,
              ),
              if (_problem != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Text(_problem!,
                      style: TextStyle(fontSize: 15, color: EesColors.error)),
                ),
              ],
              const SizedBox(height: 22),
              BusyButton(
                  label: tr('تسجيل الدخول', 'Sign in'),
                  busy: _busy,
                  onPressed: _submit),
            ],
          ),
        ),
      );
}
