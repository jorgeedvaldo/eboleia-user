import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/notification/controllers/notification_controller.dart';
import 'package:ride_sharing_user_app/features/notification/widgets/notification_card.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/features/notification/widgets/notification_shimmer.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/paginated_list_widget.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  ScrollController scrollController = ScrollController();

  @override
  void initState() {
    final NotificationController notificationController = Get.find<NotificationController>();
    final BottomMenuController menuController = Get.find<BottomMenuController>();
    // As a Dashboard tab this screen is rebuilt on every switch; reuse recent data instead of reloading.
    if(notificationController.notificationModel == null || menuController.shouldLoadTab(2)) {
      menuController.markTabLoaded(2);
      notificationController.getNotificationList(1);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return BodyWidget(
      appBar:  AppBarWidget(title: 'notification'.tr, showBackButton: false,),
      body: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          Expanded(child: GetBuilder<NotificationController>(builder: (notificationController) {
            return notificationController.notificationModel != null ?
            (notificationController.notificationModel!.data != null && notificationController.notificationModel!.data!.isNotEmpty) ?
            RefreshIndicator(
              onRefresh: () async {
                Get.find<BottomMenuController>().markTabLoaded(2);
                await notificationController.getNotificationList(1);
              },
              child: SingleChildScrollView(controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              child: PaginatedListWidget(
                scrollController: scrollController,
                totalSize: notificationController.notificationModel!.totalSize,
                offset: (notificationController.notificationModel != null && notificationController.notificationModel!.offset != null) ?
                int.parse(notificationController.notificationModel!.offset.toString()) : null,
                onPaginate: (int? offset) async {
                  await notificationController.getNotificationList(offset!);
                },

                itemView: ListView.builder(
                  itemCount: notificationController.notificationModel!.data!.length,
                  padding: const EdgeInsets.all(0),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemBuilder: (BuildContext context, int index) {
                    return NotificationCard(
                      previousNotification: index == 0 ? null : notificationController.notificationModel!.data![index - 1],
                      notification: notificationController.notificationModel!.data![index],
                      nextNotification: (index == notificationController.notificationModel!.data!.length-1) ? null : notificationController.notificationModel!.data![index + 1],
                      index: index,
                    );
                  },
                ),
              ),
            )) :
            const NoDataWidget(title: 'no_notification_found') :
            const NotificationShimmer();
          })),

          Container(height: 70),

        ]),
      ),
    );
  }
}
