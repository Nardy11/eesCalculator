import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Front%20End/log_in.dart';
import 'package:ees_calculator/Front%20End/selectionpage.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:ees_calculator/Front%20End/widgets/splash.dart';
import 'package:flutter/material.dart';

/// Connects to Firebase, then opens the home page for someone who is still
/// signed in, or the login page.
class StartPage extends StatefulWidget {
  const StartPage({super.key, required this.start});
  final Future<void> Function() start;

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    setState(() => _failed = false);
    final auth = AppServices.of(context).auth;
    try {
      await widget.start().timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Start failed: $e');
      if (mounted) setState(() => _failed = true);
      endSplash();
      return;
    }
    Widget next = const LoginPage();
    try {
      final user =
          await auth.restoreSession().timeout(const Duration(seconds: 10));
      if (user != null) next = SelectionPage(username: user.name);
    } catch (e) {
      // Signing in again always works, so this is not worth an error page.
      debugPrint('Session not restored: $e');
    }
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
    // After the new page has been drawn behind the loading screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => endSplash());
  }

  @override
  Widget build(BuildContext context) => _failed
      ? Scaffold(
          body: EmptyState(
            icon: Icons.cloud_off_outlined,
            title: tr('تعذر الاتصال', 'Could not connect'),
            body: tr('تحقق من اتصال الإنترنت ثم حاول مرة أخرى.',
                'Check your internet connection and try again.'),
            actionLabel: tr('إعادة المحاولة', 'Try again'),
            onAction: _start,
          ),
        )
      : Scaffold(
          backgroundColor: EesColors.navy,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EesLogo(width: 240),
                const SizedBox(height: 28),
                SizedBox(
                  width: 160,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: EesColors.bolt,
                    backgroundColor: EesColors.navyLight,
                    semanticsLabel: tr('جارٍ التحميل', 'Loading'),
                  ),
                ),
              ],
            ),
          ),
        );
}
