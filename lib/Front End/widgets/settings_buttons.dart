import 'package:ees_calculator/Front%20End/theme/app_theme.dart';
import 'package:ees_calculator/config/app_settings.dart';
import 'package:flutter/material.dart';

/// Language and dark mode, always in sight on the navy header of every page.
/// Each button shows what it switches to.
class SettingsButtons extends StatelessWidget {
  const SettingsButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    final phone = isPhone(context);
    final other = settings.language == AppLanguage.arabic
        ? AppLanguage.english
        : AppLanguage.arabic;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: EesColors.navyLine),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: other.name,
          child: TextButton(
            onPressed: () => settings.setLanguage(other),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: EesColors.navyLight,
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.symmetric(horizontal: phone ? 6 : 14),
              shape: shape,
            ),
            child: Text(
              phone ? (other == AppLanguage.english ? 'EN' : 'ع') : other.name,
              semanticsLabel: other.name,
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          onPressed: () => settings.setDark(!settings.dark),
          tooltip: settings.dark
              ? tr('الوضع الفاتح', 'Light mode')
              : tr('الوضع الداكن', 'Dark mode'),
          style: IconButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: EesColors.navyLight,
            fixedSize: const Size(44, 44),
            shape: shape,
          ),
          icon: Icon(settings.dark ? Icons.light_mode : Icons.dark_mode),
        ),
      ],
    );
  }
}
