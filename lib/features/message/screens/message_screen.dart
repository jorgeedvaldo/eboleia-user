import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_pop_scope_widget.dart';
import 'package:ride_sharing_user_app/features/message/widget/message_bubble.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/message/controllers/message_controller.dart';
import 'package:ride_sharing_user_app/features/notification/widgets/notification_shimmer.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/features/message/domain/models/message_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'dart:math' as math;
import 'package:ride_sharing_user_app/helper/text_scale_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class MessageScreen extends StatefulWidget {
  final String channelId;
  final String tripId;
  final String userName;
  final String bookingId;
  const MessageScreen({super.key, required this.channelId, required this.tripId, required this.userName, required this.bookingId});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {

  final ScrollController scrollController = ScrollController();
  bool _isPaginating = false;

  @override
  void initState() {
    _loadData();
    scrollController.addListener(_onScroll);
    super.initState();
  }

  @override
  void dispose() {
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    Get.find<MessageController>().unsubscribeMessageChannel(bookingId: widget.bookingId);
    super.dispose();
  }

  /// The page that has been loaded last, or null before the first page arrives.
  int? _loadedOffset(MessageController messageController) {
    return int.tryParse(messageController.messageModel?.offset?.toString() ?? '');
  }

  bool _hasMorePages(MessageController messageController) {
    final int? totalSize = messageController.messageModel?.totalSize;
    final int? offset = _loadedOffset(messageController);
    if(totalSize == null || offset == null) return false;
    final int limit = int.tryParse(messageController.messageModel?.limit?.toString() ?? '') ?? 10;
    return offset < (totalSize / (limit > 0 ? limit : 10)).ceil();
  }

  /// The list is reversed, so the max scroll extent is the oldest loaded message.
  void _onScroll() {
    if(scrollController.position.pixels >= scrollController.position.maxScrollExtent) {
      _loadNextPage();
    }
  }

  Future<void> _loadNextPage() async {
    final MessageController messageController = Get.find<MessageController>();
    if(_isPaginating || !_hasMorePages(messageController)) return;
    setState(() => _isPaginating = true);
    await messageController.getConversation(widget.channelId, _loadedOffset(messageController)! + 1);
    if(!mounted) return;
    setState(() => _isPaginating = false);
  }

  Future _loadData() async {
    ///make sure to call before getConversation to show loading
    if(Get.find<ProfileController>().profileModel?.data?.id == null) {
      await Get.find<ProfileController>().getProfileInfo();

    }
    Get.find<MessageController>().findChannelRideStatus(widget.channelId);
    Get.find<MessageController>().getConversation(widget.channelId, 1);
    Get.find<MessageController>().subscribeMessageChannel(widget.tripId, widget.bookingId);
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: CustomPopScopeWidget(
        child: Scaffold(
          body: BodyWidget(
            appBar: AppBarWidget(
              title:"${'chat_with'.tr} ${widget.userName}", showBackButton: true, centerTitle: true,
            ),
            body:  GetBuilder<MessageController>(builder: (messageController) {
              return Column(children: [
                messageController.messageModel?.data != null ?
                messageController.messageModel!.data!.isNotEmpty ?
                Expanded(child: Builder(builder: (context) {
                  final List<Message> messages = messageController.messageModel!.data!;
                  final bool hasMore = _hasMorePages(messageController);
                  return ListView.builder(
                    controller: scrollController,
                    reverse: true,
                    padding: const EdgeInsets.all(0),
                    itemCount: messages.length + (hasMore ? 1 : 0),
                    itemBuilder: (BuildContext context, int index) {
                      if(index == messages.length) {
                        return Center(child: Padding(
                          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                          child: _isPaginating ?
                          SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
                          InkWell(
                            onTap: _loadNextPage,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeLarge),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                                color: Theme.of(context).primaryColor,
                              ),
                              child: Text('view_more'.tr, style: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge, color: AppColors.secondary)),
                            ),
                          ),
                        ));
                      }
                      return ConversationBubble(
                        message: messages[index],
                        previousMessage: index != 0 ? messages[index-1] : null,
                        index: index, length: messages.length,
                      );
                    },
                  );
                })) :
                const Expanded(child: NoDataWidget(title: 'no_message_found')) :
                const Expanded(child: NotificationShimmer()),

                (messageController.pickedImageFile != null && messageController.pickedImageFile!.isNotEmpty) ?
                Container(height: 90, width: Get.width,
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: messageController.pickedImageFile!.length,
                    itemBuilder: (context, index) {
                      return  Stack(children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(height: 80, width: 80, child: Image.file(
                              File(messageController.pickedImageFile![index].path),
                              fit: BoxFit.cover,
                            )),
                          ),
                        ),
                        Positioned(right: 5, child: IconTapTarget(semanticLabel: 'remove'.tr, minSize: 36,
                          onTap: () => messageController.pickMultipleImage(true,index: index),
                          child: Icon(Icons.cancel_outlined, color: Theme.of(context).colorScheme.error),
                        )),
                      ]);
                    },
                  ),
                ) :
                const SizedBox(),

                messageController.otherFile != null ?
                Stack(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
                    height: context.textScaledHeight(25, textHeight: 17), child: Text(messageController.otherFile!.name, maxLines: 1, overflow: TextOverflow.ellipsis),),

                  Positioned(top: 0, right: 0,
                    child: IconTapTarget(semanticLabel: 'remove'.tr, minSize: 24,
                      onTap: () => messageController.pickOtherFile(true),
                      child: Icon(Icons.cancel_outlined, color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ]) :
                const SizedBox(),

                ///Message send field here.

                const SizedBox(height: Dimensions.paddingSizeLarge),
                messageController.channelRideStatus ?
                ((Get.find<ConfigController>().config?.voiceChatIsEnable ?? false) && messageController.isRecording) ?
                _VoiceRecordingRow(
                  messageController: messageController,
                  onCancel: () => messageController.cancelVoiceRecording(),
                  onSend: () => messageController.stopAndSendVoiceRecording(widget.channelId, widget.tripId),
                ) :
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Expanded(child: Container(
                    margin: const EdgeInsetsDirectional.only(
                      start: Dimensions.paddingSizeSmall,
                      end: Dimensions.paddingSizeSmall,
                      bottom: Dimensions.paddingSizeSmall,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(context).primaryColor),
                      color: Theme.of(context).cardColor,
                      borderRadius: const BorderRadius.all(Radius.circular(100)),
                    ),
                    child: Form(
                      key: messageController.conversationKey,
                      child: Row(children: [
                        const SizedBox(width: Dimensions.paddingSizeDefault),

                        Expanded(child: TextField(
                          minLines: 1,
                          controller: messageController.conversationController,
                          textCapitalization: TextCapitalization.sentences,
                          style: textMedium.copyWith(
                            fontSize: Dimensions.fontSizeLarge,
                            color:Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8),
                          ),
                          keyboardType: TextInputType.multiline,
                          maxLines: 2,
                          cursorColor: Theme.of(context).primaryColor,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: "type_here".tr,
                            hintStyle: textRegular.copyWith(
                              color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8),
                              fontSize: Dimensions.fontSizeLarge,
                            ),
                          ),
                          onChanged: (String newText) => messageController.update(),
                        )),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
                          child: IconTapTarget(semanticLabel: 'attach_image'.tr,
                            onTap: () => messageController.pickMultipleImage(false),
                            child: Image.asset(
                              Images.pickImage, color: Theme.of(context).textTheme.bodyMedium?.color,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  )),

                  Builder(builder: (context) {
                    final bool voiceChatIsEnable = Get.find<ConfigController>().config?.voiceChatIsEnable ?? false;
                    final bool hasContent = messageController.conversationController.text.trim().isNotEmpty
                        || messageController.pickedImageFile!.isNotEmpty
                        || messageController.otherFile != null;
                    final bool showMicButton = voiceChatIsEnable && !hasContent;

                    return Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).primaryColor),
                        color: showMicButton ? Theme.of(context).cardColor : Theme.of(context).primaryColor,
                        borderRadius: const BorderRadius.all(Radius.circular(50)),
                      ),
                      margin: EdgeInsetsDirectional.only(bottom: Dimensions.paddingSizeDefault, end: Dimensions.paddingSizeDefault),
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      child: messageController.isSending ?
                      SpinKitCircle(color: showMicButton ? Theme.of(context).primaryColor : Theme.of(context).cardColor, size: 20) :
                      messageController.isImagePicked ?
                      SpinKitCircle(color: showMicButton ? Theme.of(context).primaryColor : Theme.of(context).primaryColor, size: 20) :
                      showMicButton ?
                      IconTapTarget(semanticLabel: 'record_voice_message'.tr,
                        onTap: () => messageController.startVoiceRecording(),
                        child: Image.asset(
                          Images.microphone,
                          width: Dimensions.iconSizeMedium,
                          height: Dimensions.iconSizeMedium,
                          color: Theme.of(context).accentTextColor,
                        ),
                      ) :
                      IconTapTarget(semanticLabel: 'send'.tr,
                        onTap: (){
                          if(messageController.conversationController.text.trim().isEmpty
                              && messageController.pickedImageFile!.isEmpty
                              && messageController.otherFile==null) {
                            showCustomSnackBar('write_something'.tr, isError: true);
                          } else if(messageController.conversationKey.currentState!.validate()) {
                            messageController.sendMessage(widget.channelId , widget.tripId).then((value) {
                            });
                          }
                          messageController.conversationController.clear();
                        },
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Get.find<LocalizationController>().isLtr ?
                          Matrix4.rotationY(0) :
                          Matrix4.rotationY(math.pi),
                          child: Image.asset(
                            Images.sendMessage,
                            width: Dimensions.iconSizeMedium,
                            height: Dimensions.iconSizeMedium,
                            color: Theme.of(context).cardColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ]) :
                ConstrainedBox(constraints: const BoxConstraints(minHeight: 50), child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha:0.75), borderRadius: BorderRadius.circular(5),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.block),
                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                    Flexible(child: Text("you_could't_replay_you_have_no_trip".tr)),
                  ]),
                )),

              ]);
            }),
          ),
        ),
      ),
    );
  }
}

class _VoiceRecordingRow extends StatelessWidget {
  final MessageController messageController;
  final VoidCallback onCancel;
  final VoidCallback onSend;
  const _VoiceRecordingRow({required this.messageController, required this.onCancel, required this.onSend});

  String _formatDuration(Duration duration) {
    final int minutes = duration.inMinutes;
    final int seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Padding(
        padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeDefault, bottom: Dimensions.paddingSizeSmall),
        child: IconTapTarget(semanticLabel: 'delete'.tr,
          onTap: onCancel,
          child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error, size: Dimensions.iconSizeExtraLarge),
        ),
      ),

      Expanded(child: Container(
        margin: const EdgeInsetsDirectional.only(
          start: Dimensions.paddingSizeSmall,
          end: Dimensions.paddingSizeSmall,
          bottom: Dimensions.paddingSizeSmall,
        ),
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).primaryColor),
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.all(Radius.circular(100)),
        ),
        child: GetBuilder<MessageController>(
          id: MessageController.recorderUpdateId,
          builder: (messageController) => Row(children: [
            Text(
              _formatDuration(messageController.recordDuration),
              style: textMedium.copyWith(color: Theme.of(context).accentTextColor, fontSize: Dimensions.fontSizeDefault),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(child: _VoiceWaveform(amplitudes: messageController.voiceAmplitudes, color: Theme.of(context).primaryColor)),
          ]),
        ),
      )),

      Container(
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).primaryColor),
          color: Theme.of(context).primaryColor,
          borderRadius: const BorderRadius.all(Radius.circular(50)),
        ),
        margin: EdgeInsetsDirectional.only(bottom: Dimensions.paddingSizeDefault, end: Dimensions.paddingSizeDefault),
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        child: IconTapTarget(semanticLabel: 'send'.tr,
          onTap: onSend,
          child: Transform(
            alignment: Alignment.center,
            transform: Get.find<LocalizationController>().isLtr ? Matrix4.rotationY(0) : Matrix4.rotationY(math.pi),
            child: Image.asset(
              Images.sendMessage,
              width: Dimensions.iconSizeMedium,
              height: Dimensions.iconSizeMedium,
              color: AppColors.secondary,
            ),
          ),
        ),
      ),
    ]);
  }
}

class _VoiceWaveform extends StatelessWidget {
  final List<double> amplitudes;
  final Color color;
  const _VoiceWaveform({required this.amplitudes, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: amplitudes.isEmpty ?
          List.generate(3, (index) => _bar(4)) :
          amplitudes.map((amplitude) {
            final double normalized = ((amplitude + 45) / 45).clamp(0.0, 1.0);
            return _bar(4 + (normalized * 20));
          }).toList(),
        ),
      ),
    );
  }

  Widget _bar(double height) {
    return Container(
      width: 3,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
    );
  }
}
