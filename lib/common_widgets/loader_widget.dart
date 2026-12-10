import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

class LoaderWidget extends StatelessWidget {
  const LoaderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(child: Container(
        height: 88,
        width: 88,
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge)),
        alignment: Alignment.center,
        child: const AppLoader()));
  }
}
