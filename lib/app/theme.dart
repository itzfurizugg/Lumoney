import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFF806CFF);
  static const Color primary = Color(0xFF806CFF);
  static const Color onPrimary = Color(0xFF17113D);
  static const Color primaryContainer = Color(0xFFD7D0FF);
  static const Color secondary = Color(0xFF1DE5B4);
  static const Color tertiary = Color(0xFF2B235C);
  static const Color surface = Color(0xFFEEF1FF);
  static const Color surfaceContainer = Color(0xFFE5E8F7);
  static const Color surfaceContainerHigh = Color(0xFFDDE1F2);
  static const Color onSurface = Color(0xFF17152A);
  static const Color onSurfaceVariant = Color(0xFF4B4960);
  static const Color outline = Color(0xFF77758D);
  static const Color income = Color(0xFF087F68);
  static const Color expense = Color(0xFFBA1A45);
  static const Color transfer = Color(0xFF6654D9);

  static const Color textPrimary = onSurface;
  static const Color textSecondary = onSurfaceVariant;
  static const Color divider = Color(0xFFBFC9C6);
  static const Color background = surface;

  /// Returns [accent] adjusted just enough to stay legible on dark surfaces.
  static Color readableAccent(Color accent, Brightness brightness) {
    if (brightness == Brightness.light) return accent;
    final hsl = HSLColor.fromColor(accent);
    if (hsl.lightness >= 0.64) return accent;
    return hsl
        .withLightness(0.68)
        .withSaturation(hsl.saturation.clamp(0.35, 1.0))
        .toColor();
  }
}

/// Material 3 Expressive shape tokens (corner radii in logical pixels).
class AppShapes {
  AppShapes._();

  static const double none = 0;
  static const double extraSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double largeIncreased = 20;
  static const double extraLarge = 28;
  static const double extraLargeIncreased = 32;
  static const double extraExtraLarge = 48;

  static const StadiumBorder full = StadiumBorder();

  static RoundedRectangleBorder rounded(double radius) {
    return RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
  }

  static RoundedRectangleBorder topRounded(double radius) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
    );
  }
}

/// Material 3 Expressive motion tokens.
class AppMotion {
  AppMotion._();

  /// Spatial springs: position, scale, rotation and shape morphs.
  static const SpringDescription spatial = Springs.expressiveDefaultSpatial;
  static const SpringDescription spatialFast = Springs.expressiveFastSpatial;
  static const SpringDescription spatialSlow = Springs.expressiveSlowSpatial;

  /// Effects springs: color, opacity and other non-overshooting changes.
  static const SpringDescription effects = Springs.expressiveDefaultEffects;
  static const SpringDescription effectsFast = Springs.expressiveFastEffects;

  static const Curve emphasized = Easing.emphasizedDecelerate;
  static const Curve emphasizedAccelerate = Easing.emphasizedAccelerate;
  static const Curve standard = Easing.standard;

  static const Duration short = Durations.short4;
  static const Duration medium = Durations.medium2;
  static const Duration long = Durations.long1;
}

class AppTheme {
  AppTheme._();

  static const double primaryButtonHeight = 56;
  static const double secondaryButtonHeight = 56;

  static ColorScheme expressiveScheme(Color seed, Brightness brightness) {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      contrastLevel: 0.15,
    );
  }

  static ThemeData light({ColorScheme? colorScheme}) => _build(
    Brightness.light,
    colorScheme ?? expressiveScheme(AppColors.seed, Brightness.light),
  );

  static ThemeData dark({ColorScheme? colorScheme}) => _build(
    Brightness.dark,
    colorScheme ?? expressiveScheme(AppColors.seed, Brightness.dark),
  );

  static ThemeData _build(Brightness brightness, ColorScheme colorScheme) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      visualDensity: VisualDensity.standard,
    );

    final textTheme = _expressiveTextTheme(base.textTheme, colorScheme);

    return base.copyWith(
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        elevation: 0,
        indicatorColor: colorScheme.secondaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: AppShapes.rounded(AppShapes.largeIncreased),
      ),
      iconButtonTheme: IconButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: const ButtonStyle(
          sizeVariant: ButtonSizeVariant.small,
          shapeVariant: ButtonShapeVariant.round,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        variant: StyleVariant.material3Expressive,
        style: const ButtonStyle(
          sizeVariant: ButtonSizeVariant.medium,
          shapeVariant: ButtonShapeVariant.round,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, primaryButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: AppShapes.full,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, secondaryButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: AppShapes.full,
          side: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.6),
            width: 1,
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: AppShapes.full,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.small),
        ),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        backgroundColor: colorScheme.surfaceContainerLow,
        selectedColor: colorScheme.secondaryContainer,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppShapes.large),
            ),
          ),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
          ),
          visualDensity: VisualDensity.standard,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: AppShapes.rounded(AppShapes.extraLarge),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        modalBackgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        shape: AppShapes.topRounded(AppShapes.extraLarge),
        clipBehavior: Clip.antiAlias,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: AppShapes.rounded(AppShapes.large),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: BorderRadius.circular(AppShapes.small),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(
        shape: AppShapes.rounded(AppShapes.large),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
    );
  }

  static TextTheme _expressiveTextTheme(TextTheme base, ColorScheme cs) {
    final applied = base.apply(
      fontFamily: 'GoogleSansFlex',
      bodyColor: cs.onSurface,
      displayColor: cs.onSurface,
    );
    TextStyle? role(
      TextStyle? style, {
      required double size,
      required FontWeight weight,
      double? height,
      double? letterSpacing,
    }) {
      return style?.copyWith(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: cs.onSurface,
      );
    }

    return applied.copyWith(
      displayLarge: role(
        applied.displayLarge,
        size: 57,
        weight: FontWeight.w600,
        height: 1.08,
        letterSpacing: -0.6,
      ),
      displayMedium: role(
        applied.displayMedium,
        size: 45,
        weight: FontWeight.w600,
        height: 1.1,
        letterSpacing: -0.4,
      ),
      displaySmall: role(
        applied.displaySmall,
        size: 36,
        weight: FontWeight.w600,
        height: 1.12,
        letterSpacing: -0.25,
      ),
      headlineLarge: role(
        applied.headlineLarge,
        size: 32,
        weight: FontWeight.w600,
        height: 1.18,
        letterSpacing: -0.2,
      ),
      headlineMedium: role(
        applied.headlineMedium,
        size: 28,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: -0.15,
      ),
      headlineSmall: role(
        applied.headlineSmall,
        size: 24,
        weight: FontWeight.w600,
        height: 1.24,
        letterSpacing: -0.1,
      ),
      titleLarge: role(
        applied.titleLarge,
        size: 22,
        weight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.05,
      ),
      titleMedium: role(
        applied.titleMedium,
        size: 16,
        weight: FontWeight.w500,
        height: 1.32,
        letterSpacing: 0.0,
      ),
      titleSmall: role(
        applied.titleSmall,
        size: 14,
        weight: FontWeight.w500,
        height: 1.36,
        letterSpacing: 0.05,
      ),
      bodyLarge: role(
        applied.bodyLarge,
        size: 16,
        weight: FontWeight.w400,
        height: 1.5,
        letterSpacing: 0.15,
      ),
      bodyMedium: role(
        applied.bodyMedium,
        size: 14,
        weight: FontWeight.w400,
        height: 1.45,
        letterSpacing: 0.15,
      ),
      bodySmall: role(
        applied.bodySmall,
        size: 12,
        weight: FontWeight.w400,
        height: 1.4,
        letterSpacing: 0.2,
      ),
      labelLarge: role(
        applied.labelLarge,
        size: 14,
        weight: FontWeight.w500,
        height: 1.28,
        letterSpacing: 0.1,
      ),
      labelMedium: role(
        applied.labelMedium,
        size: 12,
        weight: FontWeight.w500,
        height: 1.3,
        letterSpacing: 0.2,
      ),
      labelSmall: role(
        applied.labelSmall,
        size: 11,
        weight: FontWeight.w500,
        height: 1.3,
        letterSpacing: 0.25,
      ),
    );
  }
}
