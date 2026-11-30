import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class Brand {
  static const blue = Color(0xFF1A8FE3);
  static const blueSoft = Color(0xFFE6F3FD);
  static const navy = Color(0xFF004D71);
  static const yellow = Color(0xFFFFCE00);
  static const red = Color(0xFFD11149);
  static const purple = Color(0xFF6610F2);
  static const purpleSoft = Color(0xFFDBC7FB);
  static const orange = Color(0xFFF06400);
  static const canvas = Color(0xFFF4F6F8);
  static const ink = Color(0xFF14181F);
  static const muted = Color(0xFF667381);
  static const line = Color(0xFFE3E7EB);
}

TextTheme _textTheme(Brightness brightness) {
  final base = ThemeData(brightness: brightness).textTheme;

  return base
      .copyWith(
        displayLarge: GoogleFonts.nunito(textStyle: base.displayLarge),
        displayMedium: GoogleFonts.nunito(textStyle: base.displayMedium),
        displaySmall: GoogleFonts.nunito(textStyle: base.displaySmall),
        headlineLarge: GoogleFonts.nunito(textStyle: base.headlineLarge),
        headlineMedium: GoogleFonts.nunito(textStyle: base.headlineMedium),
        headlineSmall: GoogleFonts.nunito(textStyle: base.headlineSmall),
        titleLarge: GoogleFonts.nunito(textStyle: base.titleLarge),
        titleMedium: GoogleFonts.nunito(textStyle: base.titleMedium),
        titleSmall: GoogleFonts.nunito(textStyle: base.titleSmall),
        bodyLarge: GoogleFonts.nunito(textStyle: base.bodyLarge),
        bodyMedium: GoogleFonts.nunito(textStyle: base.bodyMedium),
        bodySmall: GoogleFonts.nunito(textStyle: base.bodySmall),
        labelLarge: GoogleFonts.nunito(textStyle: base.labelLarge),
        labelMedium: GoogleFonts.nunito(textStyle: base.labelMedium),
        labelSmall: GoogleFonts.nunito(textStyle: base.labelSmall),
      )
      .apply(bodyColor: Brand.ink, displayColor: Brand.ink);
}

ThemeData _base(ColorScheme scheme) => ThemeData(
  useMaterial3: true,
  colorScheme: scheme,
  textTheme: _textTheme(Brightness.light),
  scaffoldBackgroundColor: Brand.canvas,
  dividerTheme: const DividerThemeData(color: Brand.line, thickness: 1),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Brand.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.blue,
    primary: Brand.blue,
    secondary: Brand.navy,
    error: Brand.red,
    surface: Colors.white,
  );
  final base = _base(scheme);
  const pill = StadiumBorder();
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.canvas,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: base.textTheme.titleLarge!.copyWith(
        fontWeight: FontWeight.w800,
      ),
      iconTheme: const IconThemeData(color: Brand.ink),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: const Color(0x1F001222),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      hintStyle: const TextStyle(color: Brand.muted),
      border: border(Brand.blue),
      enabledBorder: border(Brand.blue),
      focusedBorder: border(Brand.blue, 2),
      errorBorder: border(Brand.red),
      focusedErrorBorder: border(Brand.red, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.blue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB9D9F2),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        shape: pill,
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.blue,
        minimumSize: const Size(0, 44),
        side: const BorderSide(color: Brand.blue, width: 1.2),
        shape: pill,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Brand.blue),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: const BorderSide(color: Brand.line),
      backgroundColor: Colors.white,
      selectedColor: Brand.blue,
      showCheckmark: false,
      labelStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: Brand.ink,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? Brand.blue
              : Brand.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Brand.blue
              : Brand.muted,
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Brand.blue),
  );
}

ThemeData buildKantinTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.navy,
    primary: Brand.navy,
    secondary: Brand.yellow,
    error: Brand.red,
    surface: Colors.white,
  );
  final base = _base(scheme);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.canvas,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: base.textTheme.titleLarge!.copyWith(
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: const Color(0x1F001222),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: const TextStyle(color: Brand.muted),
      border: border(Brand.muted),
      enabledBorder: border(Brand.muted),
      focusedBorder: border(Brand.navy, 2),
      errorBorder: border(Brand.red),
      focusedErrorBorder: border(Brand.red, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB4CAD5),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size(0, 58),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.navy,
        minimumSize: const Size(0, 58),
        side: const BorderSide(color: Brand.navy, width: 2),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Brand.navy,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      height: 74,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Brand.ink),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 26,
          color: states.contains(WidgetState.selected)
              ? Colors.white
              : Brand.ink,
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Brand.navy),
  );
}

ButtonStyle dangerOutlinedStyle({bool pill = false, double height = 44}) =>
    OutlinedButton.styleFrom(
      foregroundColor: Brand.red,
      minimumSize: Size(0, height),
      side: const BorderSide(color: Brand.red, width: 1.6),
      shape: pill
          ? const StadiumBorder()
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

ButtonStyle dangerFilledStyle({bool pill = false}) => FilledButton.styleFrom(
  backgroundColor: Brand.red,
  foregroundColor: Colors.white,
  shape: pill
      ? const StadiumBorder()
      : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
);
