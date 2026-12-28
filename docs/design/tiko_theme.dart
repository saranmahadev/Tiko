// Tiko monochrome theme. Requires the Manrope font bundled in pubspec.yaml.
import 'package:flutter/material.dart';

abstract final class TikoColors {
  static const inkBlack = Color(0xFF111111);
  static const slateGray = Color(0xFF666666);
  static const mediumGray = Color(0xFFA3A3A3);
  static const lightGray = Color(0xFFEAEAEA);
  static const softWhite = Color(0xFFF7F7F7);
  static const pureWhite = Color(0xFFFFFFFF);
}

abstract final class TikoSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 20.0, xxl = 24.0;
}

abstract final class TikoRadius {
  static const check = 7.0, field = 12.0, button = 14.0, card = 16.0, sheet = 24.0;
}

ThemeData tikoTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final fg = dark ? TikoColors.pureWhite : TikoColors.inkBlack;
  final bg = dark ? TikoColors.inkBlack : TikoColors.pureWhite;
  final muted = dark ? TikoColors.mediumGray : TikoColors.slateGray;
  final divider = dark ? TikoColors.slateGray : TikoColors.lightGray;
  final card = dark ? TikoColors.inkBlack : TikoColors.softWhite;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: fg,
    onPrimary: bg,
    secondary: muted,
    onSecondary: bg,
    error: fg, // Errors use an icon and words, not color.
    onError: bg,
    surface: bg,
    onSurface: fg,
    onSurfaceVariant: muted,
    surfaceContainerLow: card,
    outline: muted,
    outlineVariant: divider,
  );

  TextStyle style(double size, FontWeight weight, [Color? color]) => TextStyle(
        fontFamily: 'Manrope',
        fontSize: size,
        fontWeight: weight,
        color: color ?? fg,
        height: 1.35,
      );

  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(TikoRadius.field),
        borderSide: BorderSide(color: color, width: width),
      );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(TikoRadius.button),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    fontFamily: 'Manrope',
    dividerColor: divider,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: TextTheme(
      displaySmall: style(40, FontWeight.w800),
      headlineMedium: style(28, FontWeight.w800),
      titleLarge: style(20, FontWeight.w800),
      bodyLarge: style(15, FontWeight.w600),
      bodyMedium: style(14, FontWeight.w500),
      bodySmall: style(12, FontWeight.w600, muted),
      labelLarge: style(15, FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: buttonShape,
        side: BorderSide(color: fg, width: 1.5),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border(TikoColors.mediumGray),
      enabledBorder: border(TikoColors.mediumGray),
      focusedBorder: border(fg, 2),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TikoRadius.check),
      ),
      side: BorderSide(color: muted, width: 2),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TikoRadius.sheet),
        ),
      ),
    ),
  );
}
