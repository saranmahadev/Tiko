import 'package:material_ui/material_ui.dart';

abstract final class TikoColors {
  static const inkBlack = Color(0xFF111111);
  static const slateGray = Color(0xFF666666);
  static const mediumGray = Color(0xFFA3A3A3);
  static const lightGray = Color(0xFFEAEAEA);
  static const softWhite = Color(0xFFF7F7F7);
  static const pureWhite = Color(0xFFFFFFFF);

  // Dark surfaces, from the page up.
  static const night = Color(0xFF0C0C0C);
  static const dusk = Color(0xFF181818);
  static const raised = Color(0xFF242424);
  static const edge = Color(0xFF2E2E2E);
  static const haze = Color(0xFFABABAB);
  static const track = Color(0xFF3D3D3D);
}

/// The surfaces the screens are built from.
class Tone extends ThemeExtension<Tone> {
  const Tone({
    required this.card,
    required this.hero,
    required this.onHero,
    required this.heroMuted,
    required this.heroTrack,
    required this.nav,
    required this.line,
    required this.shadow,
  });

  final Color card, hero, onHero, heroMuted, heroTrack, nav, line, shadow;

  static Tone of(BuildContext context) => Theme.of(context).extension<Tone>()!;

  @override
  Tone copyWith() => this;

  @override
  Tone lerp(Tone? other, double t) => t < 0.5 ? this : other ?? this;
}

abstract final class TikoRadius {
  static const check = 7.0, field = 12.0, button = 14.0, card = 16.0;
  static const sheet = 24.0;
}

ThemeData tikoTheme(
  Brightness brightness, {
  bool highContrast = false,
  bool still = false,
  String font = 'Manrope',
}) {
  final dark = brightness == Brightness.dark;
  final fg = dark ? TikoColors.pureWhite : TikoColors.inkBlack;
  final bg = dark ? TikoColors.night : TikoColors.softWhite;
  final muted = highContrast
      ? fg
      : (dark ? TikoColors.haze : TikoColors.slateGray);
  final divider = highContrast
      ? TikoColors.slateGray
      : (dark ? TikoColors.edge : TikoColors.lightGray);
  final card = dark ? TikoColors.dusk : TikoColors.pureWhite;
  final tone = Tone(
    card: card,
    hero: dark ? TikoColors.raised : TikoColors.inkBlack,
    onHero: TikoColors.pureWhite,
    heroMuted: dark ? TikoColors.haze : TikoColors.mediumGray,
    heroTrack: TikoColors.track,
    nav: dark ? TikoColors.raised : TikoColors.inkBlack,
    line: divider,
    shadow: TikoColors.inkBlack.withValues(alpha: dark ? 0 : 0.06),
  );
  final edge = highContrast ? TikoColors.slateGray : TikoColors.mediumGray;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: fg,
    onPrimary: bg,
    secondary: muted,
    onSecondary: bg,
    secondaryContainer: fg,
    onSecondaryContainer: bg,
    error: fg, // Errors use an icon and words, not colour.
    onError: bg,
    surface: bg,
    onSurface: fg,
    onSurfaceVariant: muted,
    surfaceContainerLow: card,
    surfaceContainerHighest: divider,
    outline: edge,
    outlineVariant: divider,
  );

  TextStyle style(double size, FontWeight weight, [Color? color]) => TextStyle(
    fontFamily: font,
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

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(TikoRadius.button),
  );

  return ThemeData(
    useMaterial3: true,
    // Phone sizing everywhere, so controls keep 48 dp targets.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    colorScheme: scheme,
    extensions: [tone],
    scaffoldBackgroundColor: bg,
    fontFamily: font,
    dividerColor: divider,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: still
        ? const PageTransitionsTheme(
            builders: {TargetPlatform.android: _NoTransition()},
          )
        : null,
    textTheme: TextTheme(
      displaySmall: style(40, FontWeight.w800),
      headlineMedium: style(28, FontWeight.w800),
      titleLarge: style(20, FontWeight.w800),
      titleMedium: style(16, FontWeight.w800),
      bodyLarge: style(15, FontWeight.w600),
      bodyMedium: style(14, FontWeight.w500),
      bodySmall: style(12, FontWeight.w600, muted),
      labelLarge: style(14, FontWeight.w800),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: fg,
      scrolledUnderElevation: 0,
      titleTextStyle: style(20, FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(48, 52),
        shape: shape,
        side: BorderSide(color: fg, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(48, 48),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: bg,
      selectedColor: fg,
      showCheckmark: false,
      labelStyle: style(13, FontWeight.w700).copyWith(
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected) ? bg : fg,
        ),
      ),
      shape: const StadiumBorder(),
      side: BorderSide(color: divider, width: 1.5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border(edge),
      enabledBorder: border(edge),
      focusedBorder: border(fg, 2),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TikoRadius.check),
      ),
      side: BorderSide(color: muted, width: 2),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: fg,
      linearTrackColor: divider,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: fg,
      contentTextStyle: style(14, FontWeight.w700, bg),
      actionTextColor: bg,
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TikoRadius.sheet),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: bg,
      indicatorColor: dark ? TikoColors.slateGray : TikoColors.lightGray,
      labelTextStyle: WidgetStatePropertyAll(style(11, FontWeight.w700)),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: fg)),
    ),
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(_, _, _, _, Widget child) => child;
}
