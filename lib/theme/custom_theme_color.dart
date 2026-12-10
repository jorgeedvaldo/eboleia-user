import 'package:material_ui/material_ui.dart';

class CustomThemeColors extends ThemeExtension<CustomThemeColors> {
  final Color blackColor;
  final Color infoColor;
  /// Loading placeholders: the resting colour and the moving highlight.
  final Color shimmerBaseColor;
  final Color shimmerHighlightColor;
  /// Light-grey fill for tiles and chips that sit on the card colour.
  final Color tileColor;

  const CustomThemeColors({

    required this.blackColor,
    required this.infoColor,
    required this.shimmerBaseColor,
    required this.shimmerHighlightColor,
    required this.tileColor,
  });

  // Predefined themes for light and dark modes
  factory CustomThemeColors.light() => const CustomThemeColors(
      blackColor: Color(0xFF111111),
      infoColor:  Color(0xFF2196F3),
      shimmerBaseColor: Color(0xFFEDEDED),
      shimmerHighlightColor: Color(0xFFF8F8F8),
      tileColor: Color(0xFFF5F5F5),
  );

  factory CustomThemeColors.dark() => const CustomThemeColors(
      blackColor: Color(0xFF111111),
      infoColor:  Color(0xFF2196F3),
      shimmerBaseColor: Color(0xFF262626),
      shimmerHighlightColor: Color(0xFF333333),
      tileColor: Color(0xFF262626),
  );

  @override
  CustomThemeColors copyWith({
    Color? blackColor,
    Color? infoColor,
    Color? shimmerBaseColor,
    Color? shimmerHighlightColor,
    Color? tileColor,
  }) {
    return CustomThemeColors(
        blackColor: blackColor ?? this.blackColor,
        infoColor: infoColor ?? this.infoColor,
        shimmerBaseColor: shimmerBaseColor ?? this.shimmerBaseColor,
        shimmerHighlightColor: shimmerHighlightColor ?? this.shimmerHighlightColor,
        tileColor: tileColor ?? this.tileColor,
    );
  }

  @override
  CustomThemeColors lerp(ThemeExtension<CustomThemeColors>? other, double t) {
    if (other is! CustomThemeColors) return this;
    return CustomThemeColors(
      blackColor: Color.lerp(blackColor, other.blackColor, t)!,
      infoColor: Color.lerp(infoColor, other.infoColor, t)!,
      shimmerBaseColor: Color.lerp(shimmerBaseColor, other.shimmerBaseColor, t)!,
      shimmerHighlightColor: Color.lerp(shimmerHighlightColor, other.shimmerHighlightColor, t)!,
      tileColor: Color.lerp(tileColor, other.tileColor, t)!,
    );
  }
}
