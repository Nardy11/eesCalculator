import 'dart:js_interop';

import 'package:ees_calculator/Front%20End/widgets/login_rules.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// A real page form, so typing, Tab, Enter and password managers are handled
/// by the browser. `web/login.css` styles it and `web/index.html` keeps its
/// keys away from Flutter.
class LoginForm extends StatefulWidget {
  const LoginForm({super.key, required this.onSubmit});
  final SignIn onSubmit;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  /// Room for every message, so the page does not jump. Matches login.css.
  static const _height = 2 * (28 + 50 + 24) + 46 + 50.0;

  bool _busy = false;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _height,
        child: HtmlElementView.fromTagName(
          tagName: 'form',
          onElementCreated: (element) => _fill(element as web.HTMLFormElement),
        ),
      );

  void _fill(web.HTMLFormElement form) {
    form
      ..id = 'ees-login'
      ..dir = AppSettings.instance.language.isRtl ? 'rtl' : 'ltr'
      ..noValidate = true
      // Fixed markup only. Messages are added as text below.
      ..innerHTML = '''
<label for="ees-email">${tr('البريد الإلكتروني', 'Email')}</label>
<div class="box"><input id="ees-email" name="email" type="email" inputmode="email"
  autocomplete="username" autocapitalize="none" spellcheck="false" enterkeyhint="next"
  placeholder="name@company.com" aria-describedby="ees-email-error"></div>
<div class="error" id="ees-email-error"></div>
<label for="ees-password">${tr('كلمة السر', 'Password')}</label>
<div class="box"><input id="ees-password" name="password" type="password"
  autocomplete="current-password" enterkeyhint="go" aria-describedby="ees-password-error">
<button class="eye" type="button" aria-pressed="false" aria-label="${tr('إظهار كلمة السر', 'Show password')}">
<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M2 12s3.6-6.5 10-6.5S22 12 22 12s-3.6 6.5-10 6.5S2 12 2 12z"/><circle cx="12" cy="12" r="3"/><path class="slash" d="M4 4l16 16"/></svg>
</button></div>
<div class="error" id="ees-password-error"></div>
<div class="problem" role="alert"></div>
<button class="submit" type="submit">${tr('تسجيل الدخول', 'Sign in')}</button>'''
          .toJS;

    T find<T extends web.Element>(String selector) =>
        form.querySelector(selector)! as T;
    final email = find<web.HTMLInputElement>('#ees-email');
    final password = find<web.HTMLInputElement>('#ees-password');
    final eye = find<web.HTMLButtonElement>('.eye');
    final submit = find<web.HTMLButtonElement>('.submit');
    final problem = find<web.HTMLElement>('.problem');

    bool check(web.HTMLInputElement input, String? message) {
      input.setAttribute('aria-invalid', '${message != null}');
      find<web.HTMLElement>('#${input.id}-error').textContent = message ?? '';
      return message == null;
    }

    void clearOnInput(web.HTMLInputElement input) => input.addEventListener(
        'input', ((web.Event _) => check(input, null)).toJS);
    clearOnInput(email);
    clearOnInput(password);

    eye.addEventListener(
      'click',
      (web.Event _) {
        final show = password.type == 'password';
        password.type = show ? 'text' : 'password';
        eye
          ..setAttribute('aria-pressed', '$show')
          ..setAttribute(
              'aria-label',
              show
                  ? tr('إخفاء كلمة السر', 'Hide password')
                  : tr('إظهار كلمة السر', 'Show password'));
        password.focus();
      }.toJS,
    );

    Future<void> signIn() async {
      final emailOk = check(email, emailProblem(email.value));
      final passwordOk = check(password, passwordProblem(password.value));
      if (_busy) return;
      if (!emailOk || !passwordOk) {
        (emailOk ? password : email).focus();
        return;
      }
      _busy = submit.disabled = true;
      problem.textContent = '';
      final message = await widget.onSubmit(email.value.trim(), password.value);
      _busy = submit.disabled = false;
      problem.textContent = message ?? '';
      if (message != null && mounted) password.focus();
    }

    form.addEventListener(
      'submit',
      (web.Event event) {
        event.preventDefault();
        signIn();
      }.toJS,
    );
  }
}
