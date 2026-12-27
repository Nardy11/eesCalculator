import 'package:flutter/material.dart';

/// Colours taken from the EES logo. Pages use these names, never raw values.
abstract final class EesColors {
  static const navy = Color(0xFF0F1B3D);
  static const navyLight = Color(0xFF1C2D5E);
  static const blue = Color(0xFF2B4FA3);
  static const sky = Color(0xFF2A8CD0);

  /// The bolt. Kept for the one main action on a page.
  static const bolt = Color(0xFFF39A1E);

  static const copper = Color(0xFFC46A35);
  static const aluminium = Color(0xFF9FB0C6);

  static const surface = Color(0xFFF3F6FB);
  static const card = Colors.white;
  static const line = Color(0xFFD5DDEB);
  static const muted = Color(0xFF55617E);
  static const error = Color(0xFFB3261E);
  static const success = Color(0xFF1D7A4C);
  static const warningFill = Color(0xFFFFF3DD);
}

/// Below this width, tables turn into cards.
const double phoneBreakpoint = 760;

bool isPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).width < phoneBreakpoint;

ThemeData buildEesTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: EesColors.blue,
    onPrimary: Colors.white,
    secondary: EesColors.bolt,
    onSecondary: EesColors.navy,
    error: EesColors.error,
    onError: Colors.white,
    surface: EesColors.card,
    onSurface: EesColors.navy,
    onSurfaceVariant: EesColors.muted,
    outline: EesColors.line,
    outlineVariant: EesColors.line,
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
      bodyColor: EesColors.navy,
      displayColor: EesColors.navy,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EesColors.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: border(EesColors.line),
      enabledBorder: border(const Color(0xFFB4C0D6)),
      focusedBorder: border(EesColors.blue, 2),
      errorBorder: border(EesColors.error),
      focusedErrorBorder: border(EesColors.error, 2),
      hintStyle: const TextStyle(color: Color(0xFF7A859E)),
      errorStyle: const TextStyle(fontSize: 13, color: EesColors.error),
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
        foregroundColor: EesColors.blue,
        side: const BorderSide(color: Color(0xFFB4C0D6)),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: buttonText,
      ),
    ),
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
