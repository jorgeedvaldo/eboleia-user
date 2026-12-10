import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';

enum AppStatus { completed, ongoing, pending, cancelled }

/// Status pill from the design system: Concluído · Em curso · Pendente · Cancelado.
class AppStatusBadge extends StatelessWidget {
  final AppStatus status;
  final String label;
  const AppStatusBadge({super.key, required this.status, required this.label});

  /// Maps the backend's trip/parcel status strings to a badge status.
  static AppStatus fromApi(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'completed': case 'delivered': case 'returned': return AppStatus.completed;
      case 'ongoing': case 'accepted': case 'picked_up': case 'out_for_pickup': return AppStatus.ongoing;
      case 'cancelled': case 'canceled': case 'failed': return AppStatus.cancelled;
      default: return AppStatus.pending;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (status) {
      AppStatus.completed => (AppColors.success, Icons.check_circle_rounded),
      AppStatus.ongoing => (AppColors.info, Icons.schedule_rounded),
      AppStatus.pending => (AppColors.warning, Icons.warning_amber_rounded),
      AppStatus.cancelled => (AppColors.error, Icons.cancel_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs + 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xxs + 2),
        Text(label, style: TextStyle(fontFamily: AppTypography.fontFamily, fontWeight: AppTypography.semiBold, fontSize: 12, color: color)),
      ]),
    );
  }
}
