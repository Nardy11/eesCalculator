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
          _AccountButton(name: username, onSignOut: () => _signOut(context)),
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
            speed: 4,
            shine: true,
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

/// The person's initial and name. Opens a menu with sign-out, so that it cannot
/// be pressed by accident.
class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.name, required this.onSignOut});
  final String name;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
        tooltip: 'الحساب',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 8),
        color: EesColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (_) => onSignOut(),
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: true,
            height: 50,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.logout, size: 20, color: EesColors.error),
                SizedBox(width: 12),
                Text('تسجيل الخروج',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: EesColors.error)),
              ],
            ),
          ),
        ],
        child: Container(
          height: 46,
          padding: const EdgeInsetsDirectional.fromSTEB(5, 0, 10, 0),
          decoration: BoxDecoration(
            color: EesColors.navyLight,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: const Color(0xFF3A4B7C)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: EesColors.sky,
                child: Text(
                  name.characters.firstOrNull ?? '؟',
                  style: const TextStyle(
                      height: 1.2,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
              ),
              if (!isPhone(context)) ...[
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(Icons.expand_more, size: 20, color: Colors.white),
            ],
          ),
        ),
      );
}
