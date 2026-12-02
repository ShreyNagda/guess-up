import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // --- 1. VIBRANT COLOR PALETTE (Yellow & Black) ---

  // Light Theme Palette (High Energy Arcade - Crisp High Contrast)
  static const Color lightPrimaryColor = Color(0xFFFFB700); // Amber Gold
  static const Color lightAccentColor = Color(
    0xFF0E0C1C,
  ); // Deep Charcoal Black
  static const Color lightScaffoldBackground = Color(
    0xFFF4F6FC,
  ); // Crisp Light Blue/Grey
  static const Color lightSurfaceColor = Colors.white;
  static const Color lightTextColor = Color(0xFF0F0C1C); // Deep Black Text

  // Dark Theme Palette (High Energy Arcade)
  static const Color darkPrimaryColor = Color(0xFFFFD600); // Electric Gold
  static const Color darkAccentColor = Color(0xFF130E26); // Dark Arcade Indigo
  static const Color darkScaffoldBackground = Color(
    0xFF0E0C1C,
  ); // Deep Arcade Canvas
  static const Color darkSurfaceColor = Color(
    0xFF1E1938,
  ); // Rich Arcade Violet Surface
  static const Color darkTextColor = Color(0xFFFFFFFF); // Pure White

  // Shared/Utility Colors
  static const Color errorColor = Color(0xFFD32F2F);
  static const Color hintColor = Color(0xFF5A6072);

  // Centralized Repeated Theme Colors
  static const Color darkBevelColor = Color(0xFF0C091A);
  static const Color darkCardColor = Color(0xFF261F47);
  static const Color goldAccentColor = Color(0xFFFFEA00);
  static const Color darkModalColor = Color(0xFF141927);
  static const Color textBlackColor = Color(0xFF0F0C1C);
  static const Color darkCardBackground = Color(0xFF131826);

  // Standardized Deck Card Styling
  static const double deckCardBorderRadius = 20.0;
  static final LinearGradient deckOverlayGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.white.withValues(alpha: 0.18),
      Colors.transparent,
      Colors.black.withValues(alpha: 0.28),
    ],
    stops: const [0.0, 0.45, 1.0],
  );
  static const List<Shadow> deckTextShadows = [
    Shadow(color: Colors.black54, offset: Offset(0, 1.5), blurRadius: 3),
  ];

  static Border deckCardBorder({
    required BuildContext context,
    bool isSelected = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color borderColor = isDark ? Colors.white : Colors.black54;
    return Border.all(
      color: isSelected ? borderColor : borderColor.withValues(alpha: 0.0),
      width: isSelected ? 4 : 0.0,
    );
  }

  static Color teamAColor = Colors.cyan.shade200;
  static Color teamBColor = Colors.pink.shade200;
  static const String teamAName = "Team A";
  static const String teamBName = "Team B";
  static const String teamAEmoji = "";
  static const String teamBEmoji = "";

  static const String fontFamily = 'LilitaOne';

  static TextStyle emojiStyle({
    required BuildContext context,
    double? fontSize,
    Color? color,
    FontWeight? fontWeight,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? Colors.white : Colors.black;
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? defaultColor,
    );
  }

  static final TextTheme _baseTextTheme = TextTheme(
    // Massive text for the Game Word (LilitaOne)
    displayLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 56,
      fontWeight: FontWeight.w900,
      letterSpacing: -1.5,
    ),
    displayMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 42,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    displaySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 32,
      fontWeight: FontWeight.w700,
    ),

    // High Impact Arcade Headlines (LilitaOne)
    headlineLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 30,
      fontWeight: FontWeight.w900,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 26,
      fontWeight: FontWeight.w800,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 22,
      fontWeight: FontWeight.w700,
    ),

    // Section Titles (LilitaOne)
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),

    // Body text (LilitaOne, lighter weight)
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w400,
    ),

    // Buttons & Labels (LilitaOne)
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w900,
      letterSpacing: 0.5,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w800,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 10,
      fontWeight: FontWeight.w800,
    ),
  );

  // --- 3. DYNAMIC TEXT COLORING ---
  static TextTheme _buildTextTheme(ThemeMode mode) {
    final isDark = mode == ThemeMode.dark;
    final textColor = isDark ? darkTextColor : lightTextColor;
    final primaryColor = isDark ? darkPrimaryColor : lightPrimaryColor;

    return _baseTextTheme.copyWith(
      displayLarge: _baseTextTheme.displayLarge?.copyWith(
        color: isDark ? primaryColor : lightAccentColor,
      ),
      displayMedium: _baseTextTheme.displayMedium?.copyWith(color: textColor),
      displaySmall: _baseTextTheme.displaySmall?.copyWith(color: textColor),

      headlineLarge: _baseTextTheme.headlineLarge?.copyWith(color: textColor),
      headlineMedium: _baseTextTheme.headlineMedium?.copyWith(color: textColor),
      headlineSmall: _baseTextTheme.headlineSmall?.copyWith(color: textColor),

      titleLarge: _baseTextTheme.titleLarge?.copyWith(color: textColor),
      titleMedium: _baseTextTheme.titleMedium?.copyWith(color: textColor),
      titleSmall: _baseTextTheme.titleSmall?.copyWith(color: textColor),

      bodyLarge: _baseTextTheme.bodyLarge?.copyWith(color: textColor),
      bodyMedium: _baseTextTheme.bodyMedium?.copyWith(color: textColor),
      bodySmall: _baseTextTheme.bodySmall?.copyWith(color: hintColor),

      labelLarge: _baseTextTheme.labelLarge?.copyWith(
        color: isDark ? lightAccentColor : lightAccentColor,
      ), // Button text is usually black on yellow
    );
  }

  // --- 4. LIGHT THEME OBJECT ---
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.light,
      primaryColor: lightPrimaryColor,
      scaffoldBackgroundColor: lightScaffoldBackground,

      colorScheme: const ColorScheme.light(
        primary: lightPrimaryColor,
        secondary: lightAccentColor,
        surface: lightSurfaceColor,
        onSurface: lightTextColor,
        onPrimary: lightAccentColor, // Black text on Yellow
        onSecondary: Colors.white,
        error: errorColor,
      ),

      textTheme: _buildTextTheme(ThemeMode.light),
      appBarTheme: AppBarTheme(
        backgroundColor: lightPrimaryColor,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 80,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.vertical(
            bottom: Radius.circular(20),
          ),
        ),
        iconTheme: IconThemeData(color: lightAccentColor),
        titleTextStyle: TextStyle(
          color: lightAccentColor,
          fontSize: 24,
          fontFamily: fontFamily,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightPrimaryColor,
          foregroundColor: lightAccentColor, // Black text
          elevation: 4,
          shadowColor: Colors.black.withAlpha(60),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _baseTextTheme.labelLarge,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightAccentColor,
          side: const BorderSide(color: lightAccentColor, width: 2.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _baseTextTheme.labelLarge?.copyWith(
            color: lightAccentColor,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: lightSurfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEEEEEE), width: 2),
        ),
      ),

      iconTheme: const IconThemeData(color: lightAccentColor, size: 30),

      dividerTheme: DividerThemeData(
        color: lightAccentColor.withAlpha(30),
        thickness: 1.5,
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: lightAccentColor,
        foregroundColor: lightPrimaryColor,
        elevation: 6,
      ),
      chipTheme: ChipThemeData(
        selectedColor: lightPrimaryColor,
        checkmarkColor: lightTextColor,
        labelStyle: TextStyle(color: lightTextColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.circular(15),
        ),
      ),
    );
  }

  // --- 5. DARK THEME OBJECT ---
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.dark,
      primaryColor: darkPrimaryColor,
      scaffoldBackgroundColor: darkScaffoldBackground,

      colorScheme: const ColorScheme.dark(
        primary: darkPrimaryColor,
        secondary: darkAccentColor, // Black/Dark Grey
        surface: darkSurfaceColor,
        onSurface: darkTextColor,
        onPrimary: darkAccentColor, // Black text on Amber
        onSecondary: Colors.white,
        error: errorColor,
      ),

      textTheme: _buildTextTheme(ThemeMode.dark),

      appBarTheme: AppBarTheme(
        backgroundColor: darkSurfaceColor,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 80,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.vertical(
            bottom: Radius.circular(20),
          ),
        ),
        iconTheme: IconThemeData(color: darkPrimaryColor), // Amber icons
        titleTextStyle: TextStyle(
          color: darkPrimaryColor, // Amber title
          fontSize: 24,
          fontFamily: fontFamily,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkPrimaryColor,
          foregroundColor: darkAccentColor, // Black text on Amber button
          elevation: 2,
          shadowColor: Colors.black.withAlpha(110),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _baseTextTheme.labelLarge,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkPrimaryColor, // Amber text
          side: const BorderSide(color: darkPrimaryColor, width: 2.0),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _baseTextTheme.labelLarge?.copyWith(
            color: darkPrimaryColor,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: darkSurfaceColor,
        elevation: 4,
        shadowColor: Colors.black.withAlpha(150),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      iconTheme: const IconThemeData(color: darkPrimaryColor, size: 30),

      dividerTheme: DividerThemeData(
        color: Colors.white.withAlpha(30),
        thickness: 1.5,
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: darkPrimaryColor,
        foregroundColor: darkAccentColor,
        elevation: 6,
      ),
      chipTheme: ChipThemeData(
        selectedColor: lightPrimaryColor.withAlpha(50),
        labelStyle: TextStyle(color: darkTextColor),
      ),
    );
  }
}

/// Semantic game color tokens that adapt to light/dark theme.
///
/// Access via `Theme.of(context).extension<AppGameColors>()!`.
@immutable
class AppGameColors extends ThemeExtension<AppGameColors> {
  /// Surface for the sticky HUD panel at the bottom.
  final Color hudSurface;

  /// Elevated surface for icon buttons, badges, modal containers.
  final Color elevatedSurface;

  /// Background for segmented controls, toggle tracks, shuffle button.
  final Color controlTrackBg;

  /// Background for content containers in modals and onboarding.
  final Color containerBg;

  /// Subtle border for general UI boundaries.
  final Color subtleBorder;

  /// Accent-tinted border for icon buttons and accent elements.
  final Color accentBorder;

  /// Primary readable text color.
  final Color textPrimary;

  /// Secondary text color (slightly muted).
  final Color textSecondary;

  /// Muted/hint text color.
  final Color textMuted;

  /// Primary icon color.
  final Color iconPrimary;

  /// Accent glow color for selections and highlights.
  final Color accentGlow;

  const AppGameColors({
    required this.hudSurface,
    required this.elevatedSurface,
    required this.controlTrackBg,
    required this.containerBg,
    required this.subtleBorder,
    required this.accentBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.iconPrimary,
    required this.accentGlow,
  });

  /// Light theme color set.
  static final light = AppGameColors(
    hudSurface: Colors.white,
    elevatedSurface: Colors.white,
    controlTrackBg: const Color(0xFFEFEFEF),
    containerBg: Colors.white,
    subtleBorder: Colors.black.withAlpha(20),
    accentBorder: Colors.black12,
    textPrimary: AppTheme.lightTextColor,
    textSecondary: const Color(0xDD000000),
    textMuted: Colors.black54,
    iconPrimary: AppTheme.lightAccentColor,
    accentGlow: AppTheme.lightPrimaryColor,
  );

  /// Dark theme color set.
  static final dark = AppGameColors(
    hudSurface: AppTheme.darkSurfaceColor,
    elevatedSurface: const Color(0xFF261F47),
    controlTrackBg: const Color(0xFF26262B),
    containerBg: const Color(0xFF1E1E28),
    subtleBorder: Colors.white.withAlpha(25),
    accentBorder: Colors.amberAccent.withAlpha(120),
    textPrimary: AppTheme.darkTextColor,
    textSecondary: Colors.white70,
    textMuted: Colors.white60,
    iconPrimary: Colors.amberAccent,
    accentGlow: Colors.amberAccent,
  );

  @override
  AppGameColors copyWith({
    Color? hudSurface,
    Color? elevatedSurface,
    Color? controlTrackBg,
    Color? containerBg,
    Color? subtleBorder,
    Color? accentBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? iconPrimary,
    Color? accentGlow,
  }) {
    return AppGameColors(
      hudSurface: hudSurface ?? this.hudSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      controlTrackBg: controlTrackBg ?? this.controlTrackBg,
      containerBg: containerBg ?? this.containerBg,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      accentBorder: accentBorder ?? this.accentBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      iconPrimary: iconPrimary ?? this.iconPrimary,
      accentGlow: accentGlow ?? this.accentGlow,
    );
  }

  @override
  AppGameColors lerp(covariant AppGameColors? other, double t) {
    if (other == null) return this;
    return AppGameColors(
      hudSurface: Color.lerp(hudSurface, other.hudSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      controlTrackBg: Color.lerp(controlTrackBg, other.controlTrackBg, t)!,
      containerBg: Color.lerp(containerBg, other.containerBg, t)!,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      iconPrimary: Color.lerp(iconPrimary, other.iconPrimary, t)!,
      accentGlow: Color.lerp(accentGlow, other.accentGlow, t)!,
    );
  }
}
