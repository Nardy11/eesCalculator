import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/functionselectionpage.dart';
import 'package:ees_calculator/Front%20End/log_in.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/app_services.dart';
import 'package:ees_calculator/Front%20End/widgets/cable_art.dart';
import 'package:ees_calculator/Front%20End/widgets/choice_tile.dart';
import 'package:ees_calculator/Front%20End/widgets/feedback.dart';
import 'package:ees_calculator/Front%20End/widgets/page_frame.dart';
import 'package:flutter/material.dart';

/// Home: choose copper or aluminium.
class SelectionPage extends StatelessWidget {
  const SelectionPage({super.key, required this.username});
  final String username;

  Future<void> _signOut(BuildContext context) async {
    final auth = AppServices.of(context).auth;
    final sure = await confirm(
      context,
      title: 'تسجيل الخروج؟',
      body: 'ستحتاج إلى كلمة السر للدخول مرة أخرى.',
      confirmLabel: 'تسجيل الخروج',
    );
    if (!sure) return;
    try {
      await auth.signOut();
    } catch (e) {
      debugPrint('Sign-out failed: $e');
      if (context.mounted) {
        showMessage(context, 'تعذر تسجيل الخروج. حاول مرة أخرى.',
            kind: MessageKind.error);
      }
      return;
    }
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'مرحبًا $username',
        actions: [
          IconButton(
            onPressed: () => _signOut(context),
            tooltip: 'تسجيل الخروج',
            color: Colors.white,
            icon: const Icon(Icons.logout),
          ),
        ],
        child: PageBody(
          maxWidth: 820,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('اختر خامة الموصل',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const Text('تُحسب الأوزان والأسعار حسب الخامة التي تختارها.',
                  style: TextStyle(fontSize: 16, color: EesColors.muted)),
              const SizedBox(height: 22),
              ChoicePair(
                first: _tile(context, CableMetal.copper),
                second: _tile(context, CableMetal.aluminium),
              ),
            ],
          ),
        ),
      );

  Widget _tile(BuildContext context, CableMetal metal) => ChoiceTile(
        art: ColoredBox(
          color: EesColors.navy,
          child: CableArt(
            metal: metal,
            angle: -.3,
            thickness: isPhone(context) ? .8 : 1.25,
          ),
        ),
        title: metal.label,
        body: 'منتجات وطلبات كابلات ${metal.label}',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                FunctionSelectionPage(metal: metal, username: username),
          ),
        ),
      );
}
