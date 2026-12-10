import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/theme/custom_theme_color.dart';

/// Builds the eBoleia [ThemeData] (light and dark) from the design-system tokens.
///
/// Legacy colorScheme slots that existing screens read are kept, mapped to the official palette:
/// surfaceTint = success, secondaryContainer = error, tertiaryContainer = warning,
/// surfaceContainer / inverseSurface = info, primaryContainer = rating stars.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final Color surface = isDark ? AppColors.darkSurface : AppColors.neutral2;
    final Color surfaceAlt = isDark ? AppColors.darkSurfaceHigh : AppColors.neutral1;
    final Color text = isDark ? Colors.white : AppColors.textPrimary;
    final Color textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final Color border = isDark ? AppColors.darkBorder : AppColors.border;
    // The header (top bar) is yellow with black content in light mode, black with white content in dark mode.
    final Color header = isDark ? AppColors.darkBackground : AppColors.primary;
    final TextTheme textTheme = AppTypography.textTheme(text, textSecondary);

    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.secondary,
      primaryContainer: AppColors.primary,
      onPrimaryContainer: AppColors.secondary,
      secondary: isDark ? AppColors.primary : AppColors.secondary,
      onSecondary: isDark ? AppColors.primary : AppColors.secondary,
      secondaryContainer: AppColors.error,
      onSecondaryContainer: textSecondary,
      tertiary: AppColors.success,
      onTertiary: border,
      tertiaryContainer: AppColors.warning,
      onTertiaryContainer: isDark ? AppColors.primary : AppColors.secondary,
      error: AppColors.error,
      onError: Colors.white,
      errorContainer: surfaceAlt,
      onErrorContainer: AppColors.primarySoft,
      surface: isDark ? AppColors.darkSurfaceHigh : AppColors.neutral1,
      onSurface: text,
      surfaceTint: AppColors.success,
      surfaceContainer: AppColors.info,
      inverseSurface: AppColors.info,
      outline: border,
      outlineVariant: border,
      secondaryFixedDim: textSecondary,
      shadow: Colors.black,
    );

    final OutlineInputBorder fieldBorder = OutlineInputBorder(borderRadius: AppRadius.fieldRadius, borderSide: BorderSide(color: border));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.fontFamily,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryColor: AppColors.primary,
      primaryColorDark: isDark ? AppColors.primary : AppColors.secondary,
      primaryColorLight: AppColors.primarySoft,
      scaffoldBackgroundColor: header,
      canvasColor: surface,
      cardColor: surface,
      dividerColor: border,
      disabledColor: AppColors.disabled,
      hintColor: AppColors.textHint,
      shadowColor: Colors.black.withValues(alpha: isDark ? 0.0 : 0.04),
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,

      appBarTheme: AppBarTheme(
        backgroundColor: header,
        foregroundColor: isDark ? Colors.white : AppColors.secondary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleMedium!.copyWith(color: isDark ? Colors.white : AppColors.secondary),
        iconTheme: IconThemeData(color: isDark ? Colors.white : AppColors.secondary, size: AppSpacing.iconSize),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.secondary,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.onDisabled,
        elevation: 0,
        minimumSize: const Size(64, AppSpacing.buttonHeight),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        textStyle: textTheme.labelLarge,
      )),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.secondary,
        minimumSize: const Size(64, AppSpacing.buttonHeight),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        textStyle: textTheme.labelLarge,
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        foregroundColor: text,
        side: BorderSide(color: text, width: 1.2),
        minimumSize: const Size(64, AppSpacing.buttonHeight),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        textStyle: textTheme.labelLarge,
      )),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
        foregroundColor: text,
        textStyle: textTheme.labelLarge,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      )),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
        hintStyle: textTheme.bodyMedium!.copyWith(color: AppColors.textHint),
        labelStyle: textTheme.bodyMedium!.copyWith(color: textSecondary),
        floatingLabelStyle: textTheme.bodyMedium!.copyWith(color: text, fontWeight: AppTypography.medium),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
        errorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.error)),
        focusedErrorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: AppColors.error, width: 1.6)),
        disabledBorder: fieldBorder.copyWith(borderSide: BorderSide(color: border.withValues(alpha: 0.6))),
        errorStyle: textTheme.bodySmall!.copyWith(color: AppColors.error),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: text,
        selectionColor: AppColors.primary.withValues(alpha: 0.4),
        selectionHandleColor: AppColors.primary,
      ),

      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius, side: BorderSide(color: border)),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: text,
        textColor: text,
        selectedColor: text,
        selectedTileColor: AppColors.primarySoft.withValues(alpha: isDark ? 0.12 : 1),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      ),
      iconTheme: IconThemeData(color: text, size: AppSpacing.iconSize),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.secondary,
        contentTextStyle: textTheme.bodyMedium!.copyWith(color: Colors.white, fontWeight: AppTypography.medium),
        actionTextColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        elevation: 0,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.sm)),
        textStyle: textTheme.bodySmall!.copyWith(color: Colors.white),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : Colors.transparent),
        checkColor: const WidgetStatePropertyAll(AppColors.secondary),
        side: BorderSide(color: textSecondary, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xs)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? (isDark ? AppColors.primary : AppColors.secondary) : textSecondary),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.secondary : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.disabled),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: surfaceAlt,
        circularTrackColor: surfaceAlt,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAlt,
        selectedColor: AppColors.primary,
        labelStyle: textTheme.labelMedium,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: text,
        unselectedLabelColor: textSecondary,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.titleSmall!.copyWith(fontWeight: AppTypography.medium),
        indicatorColor: AppColors.primary,
        dividerColor: Colors.transparent,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: text,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.secondary,
        elevation: 1,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: AppColors.secondary,
        todayBorder: const BorderSide(color: AppColors.primary),
        dayForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.secondary : text),
        dayBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),

      pageTransitionsTheme: const PageTransitionsTheme(builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      }),

      extensions: <ThemeExtension<dynamic>>[
        isDark ? CustomThemeColors.dark() : CustomThemeColors.light(),
      ],
    );
  }
}

/// Semantic colours that ThemeData has no slot for.
extension AppThemeX on ThemeData {
  CustomThemeColors get appColors => extension<CustomThemeColors>()!;

  /// Foreground for highlighted text and icons on the card/background colour. Yellow on white
  /// has too little contrast, so highlights are black in light mode and yellow in dark mode.
  Color get accentTextColor => brightness == Brightness.dark ? AppColors.primary : AppColors.secondary;

  /// Text and icons on the header / top bar ([scaffoldBackgroundColor]).
  Color get onHeaderColor => brightness == Brightness.dark ? Colors.white : AppColors.secondary;

  /// Text and icons on a yellow (primary) background.
  Color get onPrimaryColor => AppColors.secondary;
}
