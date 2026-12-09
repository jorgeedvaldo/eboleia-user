import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/message/domain/services/message_service_interface.dart';
import 'package:ride_sharing_user_app/features/message/screens/message_screen.dart';
import 'package:ride_sharing_user_app/features/message/domain/models/channel_model.dart';
import 'package:ride_sharing_user_app/features/message/domain/models/message_model.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/file_validation_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';



class MessageController extends GetxController implements GetxService{
  final MessageServiceInterface messageServiceInterface;
  MessageController({required this.messageServiceInterface});

  List <XFile>? _pickedImageFiles =[];
  List <XFile>? get pickedImageFile => _pickedImageFiles;
  bool isLoading = false;

  PlatformFile? _otherFile;
  PlatformFile? get otherFile => _otherFile;

  File? _file;
  PlatformFile? objFile;
  File? get file=> _file;

  List<MultipartBody> _selectedImageList = [];
  List<MultipartBody> get selectedImageList => _selectedImageList;

  final List<dynamic> _conversationList=[];
  List<dynamic> get conversationList => _conversationList;

  final bool _paginationLoading = true;
  bool get paginationLoading => _paginationLoading;


  final String _name='';
  String get name => _name;
  final String _image='';
  String get image => _image;


  var conversationController = TextEditingController();
  final GlobalKey<FormState> conversationKey  = GlobalKey<FormState>();

  @override
  void onInit(){
    super.onInit();
    conversationController.text = '';
  }

  @override
  void onClose() {
    _recordTimer?.cancel();
    _amplitudeSub?.cancel();
    _audioRecorder.dispose();
    unsubscribeMessageChannel();
    super.onClose();
  }

  bool isImagePicked = false;

  final AudioRecorder _audioRecorder = AudioRecorder();
  bool isRecording = false;
  Duration recordDuration = Duration.zero;
  Timer? _recordTimer;
  StreamSubscription<Amplitude>? _amplitudeSub;
  String? _recordedFilePath;
  final List<double> voiceAmplitudes = [];
  static const String recorderUpdateId = 'recorder';

  Future<void> startVoiceRecording() async {
    if (!await _audioRecorder.hasPermission()) {
      showCustomSnackBar('microphone_permission'.tr, isError: true);
      return;
    }

    final Directory tempDir = await getTemporaryDirectory();
    final String path = '${tempDir.path}/voice_message_${DateTime.now().millisecondsSinceEpoch}.m4a';

    await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);

    _recordedFilePath = path;
    isRecording = true;
    recordDuration = Duration.zero;
    voiceAmplitudes.clear();

    // Ticks only rebuild the recorder row (GetBuilder id 'recorder'), not the whole chat screen.
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      recordDuration += const Duration(seconds: 1);
      update([recorderUpdateId]);
    });

    _amplitudeSub = _audioRecorder.onAmplitudeChanged(const Duration(milliseconds: 200)).listen((amplitude) {
      voiceAmplitudes.add(amplitude.current);
      if (voiceAmplitudes.length > 20) {
        voiceAmplitudes.removeAt(0);
      }
      update([recorderUpdateId]);
    });

    update();
  }

  Future<void> cancelVoiceRecording() async {
    _recordTimer?.cancel();
    await _amplitudeSub?.cancel();
    if (await _audioRecorder.isRecording()) {
      await _audioRecorder.stop();
    }
    if (_recordedFilePath != null) {
      final File recordedFile = File(_recordedFilePath!);
      if (await recordedFile.exists()) {
        await recordedFile.delete();
      }
    }
    _recordedFilePath = null;
    isRecording = false;
    recordDuration = Duration.zero;
    voiceAmplitudes.clear();
    update();
  }

  Future<void> stopAndSendVoiceRecording(String channelId, String tripId) async {
    _recordTimer?.cancel();
    await _amplitudeSub?.cancel();
    final String? path = await _audioRecorder.stop();
    final String? recordedPath = path ?? _recordedFilePath;

    isRecording = false;
    recordDuration = Duration.zero;
    voiceAmplitudes.clear();
    update();

    if (recordedPath == null) {
      return;
    }

    final File recordedFile = File(recordedPath);
    final PlatformFile voiceFile = FileValidationHelper.platformFileFromFile(
      recordedFile,
      name: 'voice_message_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );

    if (!await FileValidationHelper.validatePlatformFileSizeAsync(file: voiceFile)) {
      await recordedFile.delete();
      return;
    }

    objFile = voiceFile;
    _recordedFilePath = null;
    await sendMessage(channelId, tripId);
  }

  void pickMultipleImage(bool isRemove,{int? index}) async {
    if(isRemove) {
      if(index != null){
        _pickedImageFiles!.removeAt(index);
        _selectedImageList.removeAt(index);
      }
    }else {
      isImagePicked = true;
      Future.delayed(const Duration(seconds: 1)).then((value) {
        update();
      });
      _pickedImageFiles = await FileValidationHelper.validateAndPickMultipleImages();
      if (_pickedImageFiles != null) {
        for(int i =0; i< _pickedImageFiles!.length; i++){
          _selectedImageList.add(MultipartBody('files[$i]',_pickedImageFiles![i]));
        }
      }
      isImagePicked = false;
    }
    update();
  }

  bool permissionGranted = false;

  Future getStoragePermission() async {
    if (await Permission.storage.request().isGranted) {
      permissionGranted = true;

    } else if (await Permission.storage.request().isPermanentlyDenied) {
      await openAppSettings();
    } else if (await Permission.storage.request().isDenied) {
      await openAppSettings();
      Permission.storage.request();
    }
    update();
  }


  void pickOtherFile(bool isRemove) async {
    if(isRemove){
      _otherFile=null;
      _file = null;
    }else{
      _otherFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: AppConstants.allowedImageExtensionsForFile,
      );
      if (_otherFile != null) {
        if(await FileValidationHelper.validatePlatformFileSizeAsync(file: _otherFile!)){
          objFile = _otherFile;
        }
      }
    }
    update();
  }

  void removeFile() async {
    _otherFile=null;
    update();
  }

  void cleanOldData(){
    _pickedImageFiles = [];
    _selectedImageList = [];
    _otherFile = null;
    _file = null;
  }



  ChannelModel? channelModel;

  Future<void> getChannelList(int offset) async{
    Response response = await messageServiceInterface.getChannelList(offset);
    if(response.statusCode == 200){
      if(offset == 1 ){
        channelModel = ChannelModel.fromJson(response.body);
      }else{
        channelModel!.totalSize =  ChannelModel.fromJson(response.body).totalSize;
        channelModel!.offset =  ChannelModel.fromJson(response.body).offset;
        channelModel!.data!.addAll(ChannelModel.fromJson(response.body).data!);
      }
      isLoading = false;
    }else{
      ApiChecker.checkApi(response);
    }
    update();
  }

  Future<void> createChannel(String userId, String? tripId) async{
    isLoading = true;
    Response response = await messageServiceInterface.createChannel(userId,tripId!);
    if(response.statusCode == 200){
      isLoading = false;
      Map map = response.body;
      String channelId = map['data']['channel']['id'];
      String tripId = map['data']['channel']['trip_id'];
      String bookingId = map['data']['channel']['booking_id'];
      Get.to(()=> MessageScreen(channelId : channelId, tripId: tripId, userName: '${map['data']['user']['first_name']} ${map['data']['user']['last_name']}', bookingId: bookingId));
    }else{
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    update();
  }



  MessageModel? messageModel;
  Future<void> getConversation(String channelId, int offset) async{
    isLoading = true;
    Response response = await messageServiceInterface.getConversation(channelId, offset);
    if(response.statusCode == 200){

      if(offset == 1 ){
        messageModel = MessageModel.fromJson(response.body);
      }else{
        messageModel!.totalSize =  MessageModel.fromJson(response.body).totalSize;
        messageModel!.offset =  MessageModel.fromJson(response.body).offset;
        // A locally inserted sent message shifts the server pages by one, so skip
        // messages that are already in the list instead of showing them twice.
        final Set<int?> existingIds = messageModel!.data!.map((message) => message.id).toSet();
        messageModel!.data!.addAll(MessageModel.fromJson(response.body).data!
            .where((message) => message.id == null || !existingIds.contains(message.id)));
      }
      isLoading = false;

    }else{
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    update();
  }

  bool isSending = false;
  Future<void> sendMessage(String channelId , String tripId) async{
    isSending = true;
    update();
    Response response = await messageServiceInterface.sendMessage(conversationController.value.text,
        channelId, tripId ,_selectedImageList, objFile);
    if(response.statusCode == 200){
      isSending = false;
      final Message? sentMessage = _sentMessageFromResponse(response.body);
      if(sentMessage != null && messageModel?.data != null) {
        _insertMessage(sentMessage);
      } else {
        // The response does not carry the created message yet, so fall back to a refetch.
        getConversation(channelId, 1);
      }
      conversationController.text='';
      _pickedImageFiles = [];
      _selectedImageList = [];
      _otherFile=null;
      objFile =null;
      _file=null;
    }
    else if(response.statusCode == 400){
      isSending = false;
      String message = response.body['errors'][0]['message'];
      if(message.contains("png  jpg  jpeg  csv  txt  xlx  xls  pdf")){
        message = "the_files_types_must_be";
      }
      if(message.contains("failed to upload")){
        message = "failed_to_upload";
      }
      _pickedImageFiles = [];
      _selectedImageList = [];
      _otherFile=null;
      objFile =null;
      _file=null;
      showCustomSnackBar(message.tr);
    }
    else{
      isSending = false;
      _pickedImageFiles = [];
      _selectedImageList = [];
      _otherFile=null;
      objFile =null;
      _file=null;
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();
  }

  /// Returns the created message when the send response contains it, otherwise null.
  Message? _sentMessageFromResponse(dynamic body) {
    try {
      if(body is! Map) return null;
      dynamic data = body['data'];
      if(data is Map && data['channel_conversation'] is Map) {
        data = data['channel_conversation'];
      }
      // The bubble decides the side from message.user, so only trust the response
      // when it carries the sender; otherwise the caller refetches page 1.
      if(data is Map<String, dynamic> && data['id'] != null && data['user'] is Map
          && (data.containsKey('message') || data.containsKey('conversation_files'))) {
        return Message.fromJson(data);
      }
    } catch (_) {}
    return null;
  }

  /// Inserts [message] at the top of the conversation unless it is already there
  /// (the send response and the Pusher event can both deliver the same message).
  void _insertMessage(Message message) {
    final List<Message>? messages = messageModel?.data;
    if(messages == null) return;
    if(message.id != null && messages.any((element) => element.id == message.id)) return;
    messages.insert(0, message);
  }

  PrivateChannel? _chatChannel;
  StreamSubscription<ChannelReadEvent>? _chatEventSubscription;
  /// The chat the screen wants to listen to; kept so it can be (re)subscribed
  /// whenever the socket (re)connects, including after the Pusher client is re-created.
  String? _pendingChatTripId;
  String? _pendingChatBookingId;
  String id ="";

  /// Cancels the chat event listener and unsubscribes the chat channel, if any.
  void unsubscribeMessageChannel({String? bookingId}) {
    if(bookingId != null && bookingId != _pendingChatBookingId) return;
    PusherHelper.removeOnConnectedListener(_onPusherConnected);
    _releaseChatChannel();
    _pendingChatTripId = null;
    _pendingChatBookingId = null;
  }

  void _releaseChatChannel() {
    _chatEventSubscription?.cancel();
    _chatEventSubscription = null;
    try {
      _chatChannel?.unsubscribe();
    } catch (_) {}
    _chatChannel = null;
  }

  void subscribeMessageChannel(String tripId, String bookingId){
    // Drop the previous subscription first so listeners never pile up.
    unsubscribeMessageChannel();

    id = tripId;
    _pendingChatTripId = tripId;
    _pendingChatBookingId = bookingId;
    PusherHelper.addOnConnectedListener(_onPusherConnected);

    if (Get.find<ConfigController>().pusherConnectionStatus == 'Connected'){
      _subscribeChatChannel();
    }
  }

  /// Called by [PusherHelper] each time the socket reaches an established connection.
  void _onPusherConnected() {
    if(_pendingChatBookingId != null) {
      _subscribeChatChannel();
    }
  }

  /// Subscribes the pending chat on the current [PusherHelper.pusherClient].
  void _subscribeChatChannel() {
    final String? tripId = _pendingChatTripId;
    final String? bookingId = _pendingChatBookingId;
    final PusherChannelsClient? client = PusherHelper.pusherClient;
    if(tripId == null || bookingId == null || client == null) return;

    _releaseChatChannel();
    id = tripId;

    final PrivateChannel channel = client.privateChannel(
      "private-customer-ride-chat.$bookingId.${Get.find<ProfileController>().profileModel?.data?.id}",
      authorizationDelegate: PusherHelper.authorizationDelegate(),
    );

    _chatChannel = channel;
    channel.subscribe();
    _chatEventSubscription = channel.bind("customer-ride-chat.$bookingId.${Get.find<ProfileController>().profileModel?.data?.id}").listen((event) {
      final dynamic data = jsonDecode(event.data!);
      // Inserting is idempotent (by message id), so a message is always shown even when its push
      // came first. It is recorded and acked only when shown, so otherwise its push still arrives.
      final String? eventId = data is Map<String, dynamic> ? PusherHelper.eventIdOf(data) : null;
      if(id == data['channel_conversation']['channel']['trip_id'] && messageModel?.data != null){
        _insertMessage(Message.fromJson(data['channel_conversation']));
        PusherHelper.markEventHandled(eventId);
        PusherHelper.ackEvent(eventId);
        update();
      }
    });
  }




  bool _channelRideStatus = true;
  bool get channelRideStatus => _channelRideStatus;
  void findChannelRideStatus(String channelId) async{
    Response response = await messageServiceInterface.findChannelRideStatus(channelId);
    if(response.body['data'] == "cancelled" || response.body['data'] == 'completed'){
      _channelRideStatus = false;
    }else{
      _channelRideStatus = true;
    }
    update();
  }

}