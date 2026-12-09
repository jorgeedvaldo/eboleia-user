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
      blackColor: Color(0xFF000000),
      infoColor:  Color(0xFF0177CD),
      shimmerBaseColor: Color(0xFFEEEEEE),
      shimmerHighlightColor: Color(0xFFFAFAFA),
      tileColor: Color(0xFFF2F2F2),
  );

  factory CustomThemeColors.dark() => const CustomThemeColors(
      blackColor: Color(0xFF000000),
      infoColor:  Color(0xFF0177CD),
      shimmerBaseColor: Color(0xFF2F2F2F),
      shimmerHighlightColor: Color(0xFF3D3D3D),
      tileColor: Color(0x14FFFFFF),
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
