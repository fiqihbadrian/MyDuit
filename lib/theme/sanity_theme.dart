import 'package:flutter/material.dart';

/// Sanity design system — color tokens.
///
/// Dark is the natural state of this system, so the dark column of the
/// design system is the one wired up here.
class SanityColors {
  const SanityColors._();

  // Brand & accent — a soft pastel blue carries the interface. On this near
  // black canvas a pastel reads as light rather than as a tint, which is why
  // every fill takes dark text: pastel on dark is 11.8:1, pastel with white
  // text would be 1.7:1 and unreadable. Red is kept for danger alone, so a
  // destructive action never competes with a decorative one for attention.
  static const Color primary = Color(0xFFAFCBEE); // fills — pairs with onPrimary
  static const Color secondary = Color(0xFF8CB6E0); // pressed, borders, indicators
  static const Color heroWarm = Color(0xFFAFCBEE);
  static const Color heroGlow = Color(0xFFC6DCF5);
  static const Color heroPink = Color(0xFF8CB6E0);

  // Surfaces
  static const Color canvas = Color(0xFF0B0B0B); // background-canvas (dark)
  static const Color bone = Color(0xFF212121); // background-bone (dark)
  static const Color surface = Color(0xFF212121);
  static const Color surfaceCard = Color(0xFF212121);
  static const Color surfaceDark = Color(0xFF0B0B0B);
  static const Color surfaceDeep = Color(0xFF0B0B0B);

  // Text
  static const Color ink = Color(0xFFFFFFFF);
  static const Color body = Color(0xFFB9B9B9);
  static const Color charcoal = Color(0xFFFFFFFF);
  static const Color ash = Color(0xFFB9B9B9);
  static const Color stone = Color(0xFF797979);
  static const Color mute = Color(0xFF797979);

  // On-color. Dark, not white: primary and secondary are pastels, and a light
  // fill only takes dark text. Error keeps white because its fill stays red.
  static const Color onPrimary = Color(0xFF0B0B0B);
  static const Color onSecondary = Color(0xFF0B0B0B);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color onDark = Color(0xFFFFFFFF);
  static const Color onDarkMute = Color(0xFFB9B9B9);

  // Lines
  static const Color hairline = Color(0xFF212121);
  static const Color hairlineStrong = Color(0xFF797979);
  static const Color divider = Color(0xFF212121);
  static const Color dividerDark = Color(0xFF353535);

  // Semantic
  static const Color success = Color(0xFF19D600);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFFC6DCF5);
  static const Color danger = Color(0xFFEF4444);
  static const Color link = Color(0xFFC6DCF5); // the blue that stays legible on dark
  static const Color ringFocus = Color(0x66AFCBEE);
}

/// Sanity radius scale. Deliberately jumps from `lg` (12) to `full` (pill);
/// nothing lives between them.
class SanityRadius {
  const SanityRadius._();

  static const double none = 0;
  static const double xs = 3;
  static const double sm = 5;
  static const double md = 6;
  static const double lg = 12;
  static const double full = 99999;

  static const BorderRadius noneAll = BorderRadius.all(Radius.circular(none));
  static const BorderRadius xsAll = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));
}

/// Sanity spacing scale, 8px base unit.
class SanitySpacing {
  const SanitySpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double section = 96;
}

/// Sanity motion tokens.
class SanityMotion {
  const SanityMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration slower = Duration(milliseconds: 500);
}

/// Sanity elevation. Depth is colorimetric plus ring shadows — never offset
/// blur shadows.
class SanityElevation {
  const SanityElevation._();

  static const List<BoxShadow> level0 = <BoxShadow>[];

  static const List<BoxShadow> level1 = <BoxShadow>[
    BoxShadow(color: SanityColors.hairline, spreadRadius: 1),
  ];

  static const List<BoxShadow> level2 = <BoxShadow>[
    BoxShadow(color: SanityColors.ringFocus, spreadRadius: 2),
  ];

  static const List<BoxShadow> level3 = <BoxShadow>[
    BoxShadow(color: SanityColors.dividerDark, spreadRadius: 1),
    BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 8)),
  ];
}

/// Typography tokens.
///
/// Poppins carries both registers — its geometric bowls read as friendly at
/// display sizes and stay plain at body sizes, which is the balance banking
/// apps land on. IBM Plex Mono is kept for genuine machine output: hex codes
/// and package names, where fixed advance widths are the point.
class SanityType {
  const SanityType._();

  /// Families are declared in pubspec and ship inside the APK. Nothing is
  /// fetched at runtime: the face is then the same online, offline, and on a
  /// device that has never seen this font before.
  static const String sansFamily = 'Poppins';
  static const String monoFamily = 'IBMPlexMono';

  static TextStyle _poppins({
    required double size,
    required FontWeight weight,
    required double height,
    double? spacing,
  }) {
    return TextStyle(
      fontFamily: sansFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      // Poppins reserves 1050 units above the baseline but only 350 below, so
      // when the line box is squeezed (`height: 1.0` on a button) the whole
      // glyph band rides above the middle of the button. Splitting the leading
      // evenly puts the cap band back on the optical centre, and it does so at
      // every size instead of only at the font's natural 1.4 ratio.
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: spacing,
      color: SanityColors.ink,
    );
  }

  // Tracking is looser than a grotesque wants: Poppins has round sidebearings
  // that collide if the negative values are carried over unchanged.
  static TextStyle displayXl() =>
      _poppins(size: 80, weight: FontWeight.w700, height: 1.0, spacing: -2.4);
  static TextStyle displayLg() =>
      _poppins(size: 48, weight: FontWeight.w600, height: 1.08, spacing: -1.2);
  static TextStyle headingLg() =>
      _poppins(size: 38, weight: FontWeight.w600, height: 1.10, spacing: -0.9);
  static TextStyle headingMd() =>
      _poppins(size: 24, weight: FontWeight.w600, height: 1.24, spacing: -0.2);
  static TextStyle bodyLg() =>
      _poppins(size: 18, weight: FontWeight.w400, height: 1.50, spacing: -0.1);
  static TextStyle bodyMd() =>
      _poppins(size: 16, weight: FontWeight.w400, height: 1.50);
  static TextStyle bodySm() =>
      _poppins(size: 15, weight: FontWeight.w400, height: 1.50);
  static TextStyle buttonMd() =>
      _poppins(size: 16, weight: FontWeight.w600, height: 1.0);
  static TextStyle caption() =>
      _poppins(size: 13, weight: FontWeight.w400, height: 1.50);

  /// Uppercase micro label. Poppins rather than mono: at 11px the tracking does
  /// the technical work and the mono adds nothing but a different skeleton.
  static TextStyle buttonSm() => _poppins(
        size: 11,
        weight: FontWeight.w600,
        height: 1.0,
        spacing: 0.6,
      ).copyWith(color: SanityColors.onDarkMute);

  static TextStyle codeMd() => const TextStyle(
        fontFamily: monoFamily,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.50,
        color: SanityColors.body,
      );

  static TextStyle codeSm() => const TextStyle(
        fontFamily: monoFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.50,
        color: SanityColors.body,
      );

  static TextTheme textTheme() {
    final TextTheme base = ThemeData.dark()
        .textTheme
        .apply(fontFamily: sansFamily, displayColor: SanityColors.ink, bodyColor: SanityColors.ink);
    return base.copyWith(
      displayLarge: displayXl(),
      displayMedium: displayLg(),
      displaySmall: headingLg(),
      headlineLarge: headingLg(),
      headlineMedium: headingMd(),
      headlineSmall: headingMd(),
      titleLarge: headingMd(),
      titleMedium: bodyLg().copyWith(fontWeight: FontWeight.w600),
      titleSmall: bodyMd().copyWith(fontWeight: FontWeight.w600),
      bodyLarge: bodyLg(),
      bodyMedium: bodyMd(),
      bodySmall: caption(),
      labelLarge: buttonMd(),
      labelMedium: buttonSm(),
      labelSmall: caption(),
    );
  }
}

/// Signature full-bleed hero band.
class SanityGradients {
  const SanityGradients._();

  static const LinearGradient hero = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      SanityColors.heroWarm,
      SanityColors.heroGlow,
      SanityColors.heroPink,
    ],
  );
}

/// Assembles the Sanity design system into a Flutter [ThemeData].
class SanityTheme {
  const SanityTheme._();

  static ThemeData dark() {
    const ColorScheme scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: SanityColors.primary,
      onPrimary: SanityColors.onPrimary,
      secondary: SanityColors.secondary,
      onSecondary: SanityColors.onSecondary,
      tertiary: SanityColors.heroGlow,
      onTertiary: SanityColors.onDark,
      error: SanityColors.danger,
      onError: SanityColors.onError,
      surface: SanityColors.surface,
      onSurface: SanityColors.ink,
      surfaceContainerLowest: SanityColors.surfaceDeep,
      surfaceContainerLow: SanityColors.canvas,
      surfaceContainer: SanityColors.surface,
      surfaceContainerHigh: SanityColors.bone,
      surfaceContainerHighest: SanityColors.dividerDark,
      onSurfaceVariant: SanityColors.body,
      outline: SanityColors.hairlineStrong,
      outlineVariant: SanityColors.hairline,
      shadow: Color(0xFF0B0B0B),
      scrim: Color(0xB3000000),
      inverseSurface: SanityColors.ink,
      onInverseSurface: SanityColors.surfaceDeep,
      inversePrimary: SanityColors.secondary,
    );

    final TextTheme text = SanityType.textTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      textTheme: text,
      primaryTextTheme: text,
      fontFamily: SanityType.sansFamily,
      scaffoldBackgroundColor: SanityColors.canvas,
      canvasColor: SanityColors.canvas,
      dividerColor: SanityColors.divider,
      dividerTheme: const DividerThemeData(
        color: SanityColors.divider,
        thickness: 1,
        space: 1,
      ),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: SanityColors.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: SanityColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: SanityType.headingMd().copyWith(fontSize: 20),
        iconTheme: const IconThemeData(color: SanityColors.ink),
        shape: const Border(
          bottom: BorderSide(color: SanityColors.hairline, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: SanityColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: SanityRadius.mdAll,
          side: const BorderSide(color: SanityColors.hairline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SanityColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: SanityRadius.mdAll),
        titleTextStyle: SanityType.headingMd().copyWith(fontSize: 20),
        contentTextStyle: SanityType.bodyMd().copyWith(color: SanityColors.body),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: SanityColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBackgroundColor: SanityColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(SanityRadius.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: SanityColors.bone,
        contentTextStyle: SanityType.bodyMd(),
        actionTextColor: SanityColors.link,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: SanityRadius.mdAll),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(SanityColors.primary),
          foregroundColor: const WidgetStatePropertyAll<Color>(SanityColors.onPrimary),
          overlayColor: const WidgetStatePropertyAll<Color>(SanityColors.secondary),
          textStyle: WidgetStatePropertyAll<TextStyle>(SanityType.buttonMd()),
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 44)),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(horizontal: SanitySpacing.lg, vertical: SanitySpacing.sm),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            StadiumBorder(),
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(SanityColors.primary),
          foregroundColor: const WidgetStatePropertyAll<Color>(SanityColors.onPrimary),
          overlayColor: const WidgetStatePropertyAll<Color>(SanityColors.secondary),
          textStyle: WidgetStatePropertyAll<TextStyle>(SanityType.buttonMd()),
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 44)),
          elevation: const WidgetStatePropertyAll<double>(0),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          foregroundColor: const WidgetStatePropertyAll<Color>(SanityColors.onDarkMute),
          overlayColor: const WidgetStatePropertyAll<Color>(SanityColors.secondary),
          textStyle: WidgetStatePropertyAll<TextStyle>(SanityType.buttonMd()),
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 44)),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: SanityColors.hairlineStrong, width: 1),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll<Color>(SanityColors.link),
          overlayColor: const WidgetStatePropertyAll<Color>(SanityColors.secondary),
          textStyle: WidgetStatePropertyAll<TextStyle>(SanityType.buttonMd()),
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 44)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: SanityRadius.smAll),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll<Color>(SanityColors.onDarkMute),
          overlayColor: const WidgetStatePropertyAll<Color>(SanityColors.secondary),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: SanityRadius.smAll),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SanityColors.surface,
        hintStyle: SanityType.bodyMd().copyWith(color: SanityColors.stone),
        labelStyle: SanityType.bodyMd().copyWith(color: SanityColors.ash),
        helperStyle: SanityType.caption().copyWith(color: SanityColors.ash),
        errorStyle: SanityType.caption().copyWith(color: SanityColors.danger),
        prefixIconColor: SanityColors.ash,
        suffixIconColor: SanityColors.ash,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SanitySpacing.md,
          vertical: SanitySpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: SanityRadius.xsAll,
          borderSide: const BorderSide(color: SanityColors.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SanityRadius.xsAll,
          borderSide: const BorderSide(color: SanityColors.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SanityRadius.xsAll,
          borderSide: const BorderSide(color: SanityColors.secondary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SanityRadius.xsAll,
          borderSide: const BorderSide(color: SanityColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: SanityRadius.xsAll,
          borderSide: const BorderSide(color: SanityColors.danger, width: 2),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(SanityColors.surfaceCard),
          surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          elevation: const WidgetStatePropertyAll<double>(0),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: SanityRadius.mdAll),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: SanityColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: SanityType.bodyMd(),
        shape: RoundedRectangleBorder(borderRadius: SanityRadius.mdAll),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SanityColors.bone,
        selectedColor: SanityColors.secondary,
        disabledColor: SanityColors.surface,
        labelStyle: SanityType.caption().copyWith(color: SanityColors.ink),
        secondaryLabelStyle: SanityType.caption().copyWith(color: SanityColors.onPrimary),
        side: const BorderSide(color: SanityColors.hairline, width: 1),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: SanitySpacing.sm,
          vertical: SanitySpacing.xs,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: SanityColors.onPrimary,
        unselectedLabelColor: SanityColors.onDarkMute,
        labelStyle: SanityType.buttonSm(),
        unselectedLabelStyle: SanityType.buttonSm(),
        indicatorColor: SanityColors.secondary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: SanityColors.divider,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SanityColors.primary,
        linearTrackColor: SanityColors.surface,
        circularTrackColor: SanityColors.surface,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: SanityColors.primary,
        inactiveTrackColor: SanityColors.surface,
        thumbColor: SanityColors.primary,
        overlayColor: SanityColors.ringFocus,
        trackHeight: 8,
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return SanityColors.bone;
          }
          return SanityColors.bone;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return SanityColors.secondary;
          }
          return SanityColors.mute;
        }),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return SanityColors.secondary;
          }
          return SanityColors.surface;
        }),
        checkColor: const WidgetStatePropertyAll<Color>(SanityColors.onPrimary),
        side: const BorderSide(color: SanityColors.hairlineStrong, width: 1),
        shape: RoundedRectangleBorder(borderRadius: SanityRadius.xsAll),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return SanityColors.secondary;
          }
          return SanityColors.mute;
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: SanityColors.onDarkMute,
        textColor: SanityColors.ink,
        titleTextStyle: SanityType.bodyMd(),
        subtitleTextStyle: SanityType.caption().copyWith(color: SanityColors.ash),
        shape: RoundedRectangleBorder(borderRadius: SanityRadius.smAll),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SanityColors.surfaceDark,
        surfaceTintColor: Colors.transparent,
        indicatorColor: SanityColors.secondary,
        elevation: 0,
        height: 60,
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(SanityType.buttonSm()),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: SanityColors.surfaceDeep,
          borderRadius: SanityRadius.smAll,
        ),
        textStyle: SanityType.caption().copyWith(color: SanityColors.onDark),
        padding: const EdgeInsets.symmetric(
          horizontal: SanitySpacing.sm,
          vertical: SanitySpacing.xs,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: const WidgetStatePropertyAll<Color>(SanityColors.dividerDark),
        radius: const Radius.circular(SanityRadius.full),
        thickness: const WidgetStatePropertyAll<double>(6),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: SanityColors.primary,
        selectionColor: SanityColors.ringFocus,
        selectionHandleColor: SanityColors.primary,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
