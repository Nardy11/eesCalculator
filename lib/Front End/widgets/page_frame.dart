import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/Front%20End/widgets/cable_art.dart';
import 'package:ees_calculator/Front%20End/widgets/settings_buttons.dart';
import 'package:flutter/material.dart';

/// Every page after login: navy header with the cable, light work area.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.metal,
    this.actions = const [],
    this.bottomBar,
    required this.child,
  });

  final String title;
  final String? subtitle;

  /// Colours the cable in the header.
  final CableMetal? metal;

  /// After the language and dark mode buttons.
  final List<Widget> actions;
  final Widget? bottomBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final phone = isPhone(context);
    final canPop = Navigator.canPop(context);
    return Scaffold(
      bottomNavigationBar: bottomBar,
      body: Column(
        children: [
          ColoredBox(
            color: EesColors.navy,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: phone ? 22 : 30,
                  child: CableArt(
                    metal: metal,
                    thickness: phone ? .30 : .42,
                    speed: 8,
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(phone ? 8 : 24, phone ? 8 : 14,
                        phone ? 8 : 24, phone ? 32 : 44),
                    child: Row(
                      children: [
                        if (canPop)
                          IconButton(
                            onPressed: () => Navigator.maybePop(context),
                            tooltip: tr('رجوع', 'Back'),
                            color: Colors.white,
                            // Mirrors itself in right-to-left layouts.
                            icon: const Icon(Icons.arrow_back),
                          )
                        else
                          const SizedBox(width: 8),
                        // On phones the lettering would be too small to read,
                        // so only the mark is shown.
                        phone
                            ? const LogoMark(height: 26)
                            : const EesLogo(width: 170),
                        Container(
                          width: 1,
                          height: 34,
                          margin:
                              EdgeInsets.symmetric(horizontal: phone ? 10 : 18),
                          color: EesColors.navyLine,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: phone ? 18 : 23,
                                    height: 1.4,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (subtitle != null)
                                Text(
                                  subtitle!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14, color: EesColors.onNavy),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const SettingsButtons(),
                        ...actions,
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: SafeArea(top: false, child: child)),
        ],
      ),
    );
  }
}

class EesLogo extends StatelessWidget {
  const EesLogo({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/logo.png',
        width: width,
        height: width * 68 / 300,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'El Masria Electrical Solutions',
      );
}

/// The "ees" circles without the company name.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 170 / 300,
          child: EesLogo(width: height * 300 / 68),
        ),
      );
}

/// Centres scrolling content and limits its width.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = 640});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(
            horizontal: isPhone(context) ? 16 : 32,
            vertical: isPhone(context) ? 20 : 36),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      );
}
