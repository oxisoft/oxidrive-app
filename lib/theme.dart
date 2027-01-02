// OxiSoft cyberpunk house style: dark, electric blue primary, no cyan, no motion.
import 'package:material_ui/material_ui.dart';

abstract final class OxiColors {
  static const bg = Color(0xFF06070C);
  static const panel = Color(0xFF0D0F18);
  static const line = Color(0xFF1F2436);
  static const text = Color(0xFFDDE1EC);
  static const muted = Color(0xFF7A8199);
  static const blue = Color(0xFF2F6BFF);
  static const blueHi = Color(0xFF5B8CFF);
  static const red = Color(0xFFFF2A3D);
  static const orange = Color(0xFFFF8A1F);
  static const magenta = Color(0xFFFF2BD6);
  static const green = Color(0xFF39FF14);
  static const amber = Color(0xFFFFC400);
}

/// No page transitions anywhere: the house style is static.
class _NoTransitions extends PageTransitionsBuilder {
  const _NoTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

ThemeData oxiTheme() {
  const scheme = ColorScheme.dark(
    primary: OxiColors.blue,
    onPrimary: Colors.white,
    secondary: OxiColors.orange,
    onSecondary: Colors.black,
    error: OxiColors.red,
    onError: Colors.white,
    surface: OxiColors.panel,
    onSurface: OxiColors.text,
    outline: OxiColors.line,
  );
  const mono = 'monospace';
  final border = const BeveledRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
    side: BorderSide(color: OxiColors.line),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: OxiColors.bg,
    fontFamily: mono,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final p in TargetPlatform.values) p: const _NoTransitions(),
      },
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: OxiColors.panel,
      labelStyle: TextStyle(color: OxiColors.muted, letterSpacing: 2),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: OxiColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: OxiColors.blue),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: OxiColors.blue,
        foregroundColor: Colors.white,
        shape: border,
        textStyle: const TextStyle(fontFamily: mono, letterSpacing: 2),
        animationDuration: Duration.zero,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: OxiColors.blueHi,
        shape: border,
        side: const BorderSide(color: OxiColors.blue),
        textStyle: const TextStyle(fontFamily: mono, letterSpacing: 2),
        animationDuration: Duration.zero,
      ),
    ),
  );
}
