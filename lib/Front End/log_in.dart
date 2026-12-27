import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Front%20End/selectionpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/cable_art.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/fields.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _hidden = true;
  bool _busy = false;
  String? _problem;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final user = await AppServices.of(context)
          .auth
          .signIn(_email.text.trim(), _password.text)
          .timeout(const Duration(seconds: 25));
      if (!mounted) return;
      TextInput.finishAutofillContext();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SelectionPage(username: user.name)),
      );
    } catch (e) {
      debugPrint('Sign-in failed: ${e.runtimeType}');
      if (!mounted) return;
      final problem = e is SignInException ? e.problem : SignInProblem.network;
      setState(() {
        _busy = false;
        _problem = switch (problem) {
          SignInProblem.wrongDetails =>
            'البريد الإلكتروني أو كلمة السر غير صحيحة.',
          SignInProblem.tooManyAttempts =>
            'محاولات كثيرة. انتظر بضع دقائق ثم حاول مرة أخرى.',
          SignInProblem.network =>
            'تعذر الاتصال. تحقق من الإنترنت ثم حاول مرة أخرى.',
          SignInProblem.noProfile =>
            'هذا الحساب غير مفعّل في النظام. تواصل مع المسؤول.',
          SignInProblem.other => 'تعذر تسجيل الدخول. حاول مرة أخرى.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    return Scaffold(
      backgroundColor: EesColors.navy,
      body: Stack(
        children: [
          Positioned.fill(
            child: CableArt(
              loop: true,
              thickness: phone ? 1.35 : 3.1,
              angle: phone ? -.10 : -.32,
              verticalPosition: phone ? .16 : .56,
              cut: phone ? .3 : -.02,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Align(
                    alignment: phone
                        ? Alignment.bottomCenter
                        : AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: phone
                          ? EdgeInsets.fromLTRB(16, box.maxHeight * .3, 16, 20)
                          : EdgeInsetsDirectional.only(
                              start: box.maxWidth * .08,
                              end: 24,
                              top: 24,
                              bottom: 24),
                      child: _Entrance(child: _card()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card() => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: EesColors.card,
          elevation: 16,
          shadowColor: Colors.black54,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: EesColors.navy,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                alignment: Alignment.center,
                child: const EesLogo(width: 250),
              ),
              const SizedBox(
                  height: 3, child: ColoredBox(color: EesColors.bolt)),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('حاسبة تكلفة الكابلات',
                            style: TextStyle(
                                fontSize: 24, fontWeight: FontWeight.w700)),
                        const Text('سجّل الدخول لحساب الأسعار وإصدار التقارير.',
                            style: TextStyle(
                                fontSize: 15, color: EesColors.muted)),
                        const SizedBox(height: 22),
                        LabelledField(
                          key: const Key('email'),
                          label: 'البريد الإلكتروني',
                          controller: _email,
                          hint: 'name@company.com',
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username],
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return 'اكتب البريد الإلكتروني';
                            return _emailPattern.hasMatch(text)
                                ? null
                                : 'البريد الإلكتروني غير صالح';
                          },
                        ),
                        const SizedBox(height: 16),
                        LabelledField(
                          key: const Key('password'),
                          label: 'كلمة السر',
                          controller: _password,
                          textDirection: TextDirection.ltr,
                          obscureText: _hidden,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _signIn(),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidden = !_hidden),
                            tooltip:
                                _hidden ? 'إظهار كلمة السر' : 'إخفاء كلمة السر',
                            icon: Icon(_hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                          ),
                          validator: (value) =>
                              (value ?? '').isEmpty ? 'اكتب كلمة السر' : null,
                        ),
                        if (_problem != null) ...[
                          const SizedBox(height: 14),
                          Semantics(
                            liveRegion: true,
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    size: 20, color: EesColors.error),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_problem!,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          color: EesColors.error)),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        BusyButton(
                          label: 'تسجيل الدخول',
                          busy: _busy,
                          onPressed: _signIn,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// The card settles into place once, when the page opens.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
    );
  }
}
