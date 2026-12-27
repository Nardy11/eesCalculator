import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Front%20End/selectionpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/cable_art.dart';
import 'package:ees_calculator/Front%20End/widgets/login_form.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:ees_calculator/Front%20End/widgets/settings_menu.dart';
import 'package:flutter/material.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  /// Returns what went wrong, or null after opening the home page.
  Future<String?> _signIn(String email, String password) async {
    try {
      final user = await AppServices.of(context)
          .auth
          .signIn(email, password)
          .timeout(const Duration(seconds: 25));
      if (!mounted) return null;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SelectionPage(username: user.name)),
      );
      return null;
    } catch (e) {
      debugPrint('Sign-in failed: ${e.runtimeType}');
      final problem = e is SignInException ? e.problem : SignInProblem.network;
      return switch (problem) {
        SignInProblem.wrongDetails => tr(
            'البريد الإلكتروني أو كلمة السر غير صحيحة.',
            'The email or password is wrong.'),
        SignInProblem.tooManyAttempts => tr(
            'محاولات كثيرة. انتظر بضع دقائق ثم حاول مرة أخرى.',
            'Too many attempts. Wait a few minutes and try again.'),
        SignInProblem.network => tr(
            'تعذر الاتصال. تحقق من الإنترنت ثم حاول مرة أخرى.',
            'Could not connect. Check your internet and try again.'),
        SignInProblem.noProfile => tr(
            'هذا الحساب غير مفعّل في النظام. تواصل مع المسؤول.',
            'This account is not set up yet. Contact your administrator.'),
        SignInProblem.other => tr('تعذر تسجيل الدخول. حاول مرة أخرى.',
            'Could not sign in. Try again.'),
      };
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
              thickness: phone ? 1.35 : 3.1,
              angle: phone ? -.10 : -.32,
              verticalPosition: phone ? .16 : .5,
              cut: phone ? .3 : .46,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                // The phone keyboard is open, or the phone lies on its side.
                final compact = box.maxHeight < 560;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Align(
                      alignment: compact
                          ? Alignment.topCenter
                          : phone
                              ? Alignment.bottomCenter
                              : Alignment.center,
                      child: Padding(
                        padding: compact
                            ? const EdgeInsets.all(10)
                            : EdgeInsets.all(phone ? 16 : 24),
                        child: _Entrance(child: _card(compact)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: HeaderMenu.settings(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// In a compact card only the form is left, so that both fields stay above
  /// the keyboard.
  Widget _card(bool compact) => ConstrainedBox(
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
              if (!compact)
                Container(
                  color: EesColors.navy,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                  alignment: Alignment.center,
                  child: const EesLogo(width: 250),
                ),
              if (!compact)
                const SizedBox(
                    height: 3, child: ColoredBox(color: EesColors.bolt)),
              Padding(
                key: const ValueKey('form'),
                padding: compact
                    ? const EdgeInsets.fromLTRB(20, 14, 20, 14)
                    : const EdgeInsets.fromLTRB(24, 24, 24, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!compact) ...[
                      Text(tr('حاسبة تكلفة الكابلات', 'Cable cost calculator'),
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700)),
                      Text(
                          tr('سجّل الدخول لحساب الأسعار وإصدار التقارير.',
                              'Sign in to calculate prices and create reports.'),
                          style:
                              TextStyle(fontSize: 15, color: EesColors.muted)),
                      const SizedBox(height: 22),
                    ],
                    LoginForm(
                        // Another language needs a new page form.
                        key: ValueKey(AppSettings.instance.language),
                        onSubmit: _signIn),
                  ],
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
