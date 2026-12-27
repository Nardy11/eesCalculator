import 'package:ees_calculator/config/app_settings.dart';
import 'package:flutter/material.dart';

/// Colours taken from the EES logo. Pages use these names, never raw values.
///
/// The getters change with dark mode. `EesApp` rebuilds every page when it is
/// switched, so they can be read anywhere in a build method.
abstract final class EesColors {
  // The same in both modes: header, bars, buttons and the cable.
  static const navy = Color(0xFF0F1B3D);
  static const navyLight = Color(0xFF1C2D5E);
  static const navyLine = Color(0xFF3A4B7C);

  /// Secondary text on navy.
  static const onNavy = Color(0xFFC3CEE6);
  static const blue = Color(0xFF2B4FA3);
  static const sky = Color(0xFF2A8CD0);

  /// The bolt. Kept for the one main action on a page.
  static const bolt = Color(0xFFF39A1E);
  static const copper = Color(0xFFC46A35);
  static const aluminium = Color(0xFF9FB0C6);
  static const errorFill = Color(0xFFB3261E);
  static const successFill = Color(0xFF1D7A4C);

  static bool get _dark => AppSettings.instance.dark;
  static Color _pick(int light, int dark) => Color(_dark ? dark : light);

  /// Text.
  static Color get ink => _pick(0xFF0F1B3D, 0xFFE8EDF8);
  static Color get muted => _pick(0xFF55617E, 0xFFA6B2D0);
  static Color get placeholder => _pick(0xFF6B7691, 0xFF8995B5);

  /// Links, outlined buttons and headings inside a form.
  static Color get accent => _pick(0xFF2B4FA3, 0xFF93B7F7);
  static Color get error => _pick(0xFFB3261E, 0xFFFFA39A);

  /// Behind everything, on top of it, and a quiet block inside a page.
  static Color get surface => _pick(0xFFF3F6FB, 0xFF0A1125);
  static Color get card => _pick(0xFFFFFFFF, 0xFF141E3C);
  static Color get tint => _pick(0xFFE4ECF8, 0xFF1D2A52);
  static Color get stripe => _pick(0xFFF8FAFD, 0xFF18234A);
  static Color get selected => _pick(0xFFEAF1FD, 0xFF21346A);

  static Color get line => _pick(0xFFD5DDEB, 0xFF2B3966);
  static Color get fieldBorder => _pick(0xFFB4C0D6, 0xFF485A8E);
}

/// Below this width, tables turn into cards.
const double phoneBreakpoint = 760;

bool isPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < phoneBreakpoint;

ThemeData buildEesTheme() {
  final dark = AppSettings.instance.dark;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? const Color(0xFF3D66C6) : EesColors.blue,
    onPrimary: Colors.white,
    secondary: EesColors.bolt,
    onSecondary: EesColors.navy,
    error: EesColors.error,
    onError: dark ? EesColors.navy : Colors.white,
    surface: EesColors.card,
    onSurface: EesColors.ink,
    onSurfaceVariant: EesColors.muted,
    outline: EesColors.fieldBorder,
    outlineVariant: EesColors.line,
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'IBMPlexSansArabic',
    scaffoldBackgroundColor: EesColors.surface,
  );

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  const buttonText = TextStyle(
    fontFamily: 'IBMPlexSansArabic',
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: EesColors.ink,
      displayColor: EesColors.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EesColors.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: border(EesColors.line),
      enabledBorder: border(EesColors.fieldBorder),
      focusedBorder: border(EesColors.accent, 2),
      errorBorder: border(EesColors.error),
      focusedErrorBorder: border(EesColors.error, 2),
      hintStyle: TextStyle(color: EesColors.placeholder),
      errorStyle: TextStyle(fontSize: 13, color: EesColors.error),
      errorMaxLines: 2,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        foregroundColor: EesColors.accent,
        side: BorderSide(color: EesColors.fieldBorder),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: EesColors.accent,
        minimumSize: const Size(48, 48),
        textStyle: buttonText,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: EesColors.muted, width: 1.8),
    ),
    dialogTheme: DialogThemeData(backgroundColor: EesColors.card),
    dividerColor: EesColors.line,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: EesColors.navy,
      contentTextStyle: const TextStyle(
          fontFamily: 'IBMPlexSansArabic', fontSize: 15, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _FadeThroughBuilder(),
      },
    ),
  );
}

/// Orange button for the main action.
final ButtonStyle boltButton = FilledButton.styleFrom(
  backgroundColor: EesColors.bolt,
  foregroundColor: EesColors.navy,
  disabledBackgroundColor: const Color(0xFFF7D6A2),
  disabledForegroundColor: EesColors.navy,
);

class _FadeThroughBuilder extends PageTransitionsBuilder {
  const _FadeThroughBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    );
  }
}
