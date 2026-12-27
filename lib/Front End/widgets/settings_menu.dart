import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:flutter/material.dart';

/// Language and dark mode, as items for a menu on any page. Each one names
/// what it switches to.
List<PopupMenuEntry<VoidCallback>> settingsItems() {
  final settings = AppSettings.instance;
  final other = settings.language == AppLanguage.arabic
      ? AppLanguage.english
      : AppLanguage.arabic;
  return [
    menuItem(Icons.language, other.name, () => settings.setLanguage(other)),
    menuItem(
      settings.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
      settings.dark
          ? tr('الوضع الفاتح', 'Light mode')
          : tr('الوضع الداكن', 'Dark mode'),
      () => settings.setDark(!settings.dark),
    ),
  ];
}

PopupMenuItem<VoidCallback> menuItem(
  IconData icon,
  String label,
  VoidCallback onChosen, {
  Color? color,
}) =>
    PopupMenuItem(
      value: onChosen,
      height: 50,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 21, color: color ?? EesColors.muted),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: color ?? EesColors.ink)),
        ],
      ),
    );

/// A menu button for the navy header.
class HeaderMenu extends StatelessWidget {
  const HeaderMenu({
    super.key,
    required this.tooltip,
    required this.items,
    required this.child,
  });

  /// The language and dark mode menu.
  factory HeaderMenu.settings() => HeaderMenu(
        tooltip: tr('اللغة والمظهر', 'Language and appearance'),
        items: settingsItems,
        child: const SizedBox.square(
          dimension: 46,
          child: Icon(Icons.tune, color: Colors.white),
        ),
      );

  final String tooltip;
  final List<PopupMenuEntry<VoidCallback>> Function() items;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 8),
        color: EesColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: EesColors.line),
        ),
        onSelected: (chosen) => chosen(),
        itemBuilder: (_) => items(),
        child: child,
      );
}
