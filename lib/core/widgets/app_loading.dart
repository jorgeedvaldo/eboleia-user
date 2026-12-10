import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:shimmer_animation/shimmer_animation.dart';

/// Animated circular loader in the brand yellow (as in the splash screen).
class AppLoader extends StatelessWidget {
  final double size;
  final double strokeWidth;
  final Color? color;
  const AppLoader({super.key, this.size = 36, this.strokeWidth = 3.5, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size, height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        strokeCap: StrokeCap.round,
        color: color ?? AppColors.primary,
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
    );
  }
}

/// Grey placeholder block for skeleton loaders.
class AppSkeleton extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const AppSkeleton({super.key, this.width, this.height = 16, this.radius = AppRadius.sm});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer(
      color: isDark ? const Color(0xFF3A3A3A) : Colors.white,
      child: Container(
        width: width, height: height,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceHigh : const Color(0xFFEDEDED),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
