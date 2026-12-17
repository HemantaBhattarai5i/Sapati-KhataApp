import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Appearance selected in Settings. `system` follows the phone's theme.
enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.code);

  final String code;

  ThemeMode get material => switch (this) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };
}

AppThemeMode appThemeModeFromCode(String? code) {
  for (final mode in AppThemeMode.values) {
    if (mode.code == code) return mode;
  }
  return AppThemeMode.system;
}

/// The appearance currently being painted. Screens reference [AppColors]
/// directly, so the palette is switched once per app build (like the active
/// language) and every const-free widget style picks up the new colors.
enum AppAppearance { light, dark }

AppAppearance activeAppearance = AppAppearance.light;

bool get isDarkAppearance => activeAppearance == AppAppearance.dark;

void setActiveAppearance(AppAppearance appearance) {
  activeAppearance = appearance;
}

/// iOS-style system colors. Light uses the familiar white / grouped-background
/// palette; dark uses the iOS elevated-surface palette.
class AppColors {
  // Graphite is the only accent: black on light, white on dark — the classic
  // monochrome iPhone look. No blue anywhere.
  static Color get maroon => isDarkAppearance
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF1C1C1E);
  static Color get maroonDark => isDarkAppearance
      ? const Color(0xFFE5E5EA)
      : const Color(0xFF3A3A3C);
  static Color get cream => isDarkAppearance
      ? const Color(0xFF000000)
      : const Color(0xFFF2F2F7);
  static Color get paper =>
      isDarkAppearance ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
  static Color get elevated =>
      isDarkAppearance ? const Color(0xFF2C2C2E) : const Color(0xFFFFFFFF);
  static Color get gold => const Color(0xFF8E8E93);
  static Color get goldSoft => isDarkAppearance
      ? const Color(0xFF2C2C2E)
      : const Color(0xFFE5E5EA);
  static Color get ink =>
      isDarkAppearance ? const Color(0xFFF5F5F7) : const Color(0xFF1C1C1E);
  static Color get muted =>
      isDarkAppearance ? const Color(0xFF98989E) : const Color(0xFF6E6E73);
  static Color get green => isDarkAppearance
      ? const Color(0xFF30D158)
      : const Color(0xFF248A3D);
  static Color get greenSoft => isDarkAppearance
      ? const Color(0xFF123524)
      : const Color(0xFFE7F7EA);
  static Color get red => isDarkAppearance
      ? const Color(0xFFFF453A)
      : const Color(0xFFD70015);
  static Color get redSoft => isDarkAppearance
      ? const Color(0xFF3B1918)
      : const Color(0xFFFFECE9);
  static Color get line =>
      isDarkAppearance ? const Color(0xFF38383A) : const Color(0xFFE5E5EA);

  /// Text/icons placed on top of [maroon] (the graphite accent).
  static Color get onAccent =>
      isDarkAppearance ? const Color(0xFF1C1C1E) : Colors.white;

  /// The large balance card: solid graphite in light, raised gray in dark.
  static List<Color> get heroGradient => isDarkAppearance
      ? const [Color(0xFF333336), Color(0xFF1C1C1E)]
      : const [Color(0xFF1C1C1E), Color(0xFF3A3A3C)];
  static Color get heroText => Colors.white;
  static Color get heroMuted => Colors.white.withValues(alpha: 0.68);
  static Color get heroLine => Colors.white.withValues(alpha: 0.16);
  static Color get legal => isDarkAppearance
      ? const Color(0xFF9FB4D8)
      : const Color(0xFF4A5B7A);
  static Color get legalSoft => isDarkAppearance
      ? const Color(0xFF1E2A3D)
      : const Color(0xFFE9EEF6);
  static Color get white => Colors.white;
}

class AppTheme {
  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    setActiveAppearance(dark ? AppAppearance.dark : AppAppearance.light);

    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.maroon,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.maroon,
          onPrimary: Colors.white,
          primaryContainer: AppColors.goldSoft,
          onPrimaryContainer: AppColors.maroon,
          secondary: AppColors.gold,
          onSecondary: Colors.white,
          surface: AppColors.paper,
          onSurface: AppColors.ink,
          error: AppColors.red,
          outline: AppColors.line,
          outlineVariant: AppColors.line,
          surfaceContainerHighest: AppColors.elevated,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Render adaptive widgets (switches, selection controls) the iPhone way
      // on every platform.
      platform: TargetPlatform.iOS,
      fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
      scaffoldBackgroundColor: AppColors.cream,
      splashFactory: InkRipple.splashFactory,
      // Cupertino-style edge swipe/push transitions on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          bodyColor: AppColors.ink,
          displayColor: AppColors.ink,
        )
        .copyWith(
          displaySmall: base.textTheme.displaySmall?.copyWith(
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontSize: 27,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontSize: 22,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            height: 1.3,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(
            fontSize: 17,
            height: 1.5,
          ),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(
            fontSize: 15,
            height: 1.5,
          ),
          bodySmall: base.textTheme.bodySmall?.copyWith(
            fontSize: 13,
            height: 1.45,
            color: AppColors.muted,
          ),
          labelLarge: base.textTheme.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: AppColors.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.line, width: 0.5),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: AppColors.line, width: 0.5)),
        titleTextStyle: TextStyle(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: AppColors.ink, size: 22),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.paper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        labelStyle: TextStyle(
          fontSize: 15,
          color: AppColors.muted,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 15,
          color: AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(fontSize: 16, color: AppColors.muted),
        helperStyle: TextStyle(fontSize: 13, color: AppColors.muted),
        errorStyle: TextStyle(fontSize: 13, color: AppColors.red),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: AppColors.line, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: AppColors.line, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: AppColors.ink, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: AppColors.red, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          borderSide: BorderSide(color: AppColors.red, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          backgroundColor: AppColors.maroon,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          textStyle: const TextStyle(
            fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          backgroundColor: AppColors.elevated,
          foregroundColor: AppColors.ink,
          side: BorderSide.none,
          textStyle: const TextStyle(
            fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          textStyle: const TextStyle(
            fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.maroon,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.maroon : AppColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? AppColors.maroon : AppColors.muted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDarkAppearance
            ? const Color(0xFF3A3A3C)
            : const Color(0xFF1C1C1E),
        contentTextStyle: const TextStyle(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          fontSize: 15,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          fontSize: 16,
          height: 1.5,
          color: AppColors.ink,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.maroon,
        textColor: AppColors.ink,
        tileColor: AppColors.paper,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.paper,
        selectedColor: AppColors.goldSoft,
        side: BorderSide(color: AppColors.line),
        labelStyle: TextStyle(
          fontFamily: 'Inter', fontFamilyFallback: ['NotoSansDevanagari'],
          fontSize: 14,
          color: AppColors.ink,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return null;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.maroon;
          return AppColors.line;
        }),
      ),
    );
  }
}
