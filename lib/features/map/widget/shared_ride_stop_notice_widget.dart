import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/helper/duration_helper.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
/// Shared ride: tells the passenger the driver serves another passenger first,
/// e.g. "Picking up another passenger first · 4 Min". Hidden otherwise.
class SharedRideStopNoticeWidget extends StatelessWidget {
  final RideController rideController;
  const SharedRideStopNoticeWidget({super.key, required this.rideController});

  /// The other passenger's stop the notice is about, or null when no notice applies.
  static RouteStop? otherPassengerStop(RideController rideController) {
    final List<RouteStop>? stops = rideController.remainingDistanceModel.isNotEmpty
        ? rideController.remainingDistanceModel[0].stops : null;
    return stops == null || stops.isEmpty || stops.first.isMine ? null : stops.first;
  }

  /// True while the notice is shown; the sheets then hide the server `next_stop.label`
  /// so the same wait is not shown twice.
  static bool isShown(RideController rideController) => otherPassengerStop(rideController) != null;

  @override
  Widget build(BuildContext context) {
    final RouteStop? stop = otherPassengerStop(rideController);
    if(stop == null) {
      return const SizedBox();
    }

    final String label = stop.kind == 'pickup' ? 'picking_up_another_passenger_first'.tr
        : stop.kind == 'drop' ? 'dropping_off_another_passenger_first'.tr
        : 'stopping_for_another_passenger_first'.tr;

    return Padding(
      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeExtraSmall),
      child: Text(
        stop.durationSec == null ? label : '$label · ${DurationHelper.fromSeconds(stop.durationSec)}',
        style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).accentTextColor),
      ),
    );
  }
}
