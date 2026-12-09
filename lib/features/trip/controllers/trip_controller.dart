import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/trip/domain/models/trip_cancelation_cause_list_model.dart';
import 'package:ride_sharing_user_app/features/trip/domain/models/trip_model.dart';
import 'package:ride_sharing_user_app/features/trip/domain/services/service_interface.dart';

class TripController extends GetxController implements GetxService {
  final TripServiceInterface tripServiceInterface;
  TripController({required this.tripServiceInterface});

  final List<String> _filterList = ['all_time', 'today', 'previous_day', 'custom_date'];
  final List<String> _statusList = ['all', 'ongoing', 'cancelled', 'completed','returned'];
  int statusIndex = 0;
  int filterIndex = 0;
  bool _showCustomDate = false;
  String _filterStartDate = '';
  String _filterEndDate = '';
  TripModel? tripModel;

  List<String> get filterList => _filterList;
  bool get showCustomDate => _showCustomDate;
  String get filterStartDate => _filterStartDate;
  String get filterEndDate => _filterEndDate;

  void initData() {
    filterIndex = 0;
    statusIndex = 0;
    _showCustomDate = false;
    _filterStartDate = '';
    _filterEndDate = '';
  }

  void setStatusIndex(int index){
    statusIndex = index;
    getTripList(1,reload: true);
    update();
  }
  void setFilterTypeName(int index) {
    filterIndex = index;
    getTripList(1, reload: true);
    update();
  }

  /// Incremented per first-page request; a response whose id is no longer current (the tab or
  /// filter changed meanwhile) is dropped so it can't overwrite the newer list. A next-page request
  /// keeps the current id, so it is dropped too if a new first page was requested in between.
  int _reqId = 0;

  Future<void> getTripList(int offset, {bool reload = false}) async {
    final int reqId = offset == 1 ? ++_reqId : _reqId;
    if(reload) {
      tripModel = null;
      update();
    }
    Response response = await tripServiceInterface.getTripList('ride_request', offset, _filterStartDate, _filterEndDate, _filterList[filterIndex], _statusList[statusIndex]);
    if(reqId != _reqId) {
      return;
    }
    if (response.statusCode == 200) {
      final TripModel page = TripModel.fromJson(response.body);
      if(offset == 1) {
        tripModel = page;
      }else {
        tripModel?.data!.addAll(page.data ?? []);
        tripModel?.offset = page.offset;
        tripModel?.totalSize = page.totalSize;
      }
    } else {
      ApiChecker.checkApi(response);
    }
    update();
  }

  void updateShowCustomDateState(bool state){
    _showCustomDate = state;
    update();
  }

  void setFilterDateRangeValue({String? start, String? end}) {
    filterIndex = _filterList.length - 1;
    _filterStartDate = start ?? '';
    _filterEndDate = end ?? '';
    getTripList(1);
    update();
  }


  TripCancellationCauseList? rideCancellationReasonList;
  TripCancellationCauseList? parcelCancellationReasonList;
  TextEditingController othersCancellationController = TextEditingController();

  int rideCancellationCauseCurrentIndex = 0;
  int parcelCancellationCauseCurrentIndex = 0;


  void getRideCancellationReasonList() async{
    Response response = await tripServiceInterface.getRideCancellationReasonList();

    if(response.statusCode == 200){
      rideCancellationReasonList = TripCancellationCauseList.fromJson(response.body);
      rideCancellationReasonList?.data?.ongoingRide?.add('other'.tr);
      rideCancellationReasonList?.data?.acceptedRide?.add('other'.tr);
    }else{
      ApiChecker.checkApi(response);
    }
  }

  void getParcelCancellationReasonList() async{
    Response response = await tripServiceInterface.getParcelCancellationReasonList();

    if(response.statusCode == 200){
      parcelCancellationReasonList = TripCancellationCauseList.fromJson(response.body);
      parcelCancellationReasonList?.data?.ongoingRide?.add('other'.tr);
      parcelCancellationReasonList?.data?.acceptedRide?.add('other'.tr);

    }else{
      ApiChecker.checkApi(response);
    }
  }

  void setRideCancellationCurrentIndex(int index){
    rideCancellationCauseCurrentIndex = index;
  }

  void setParcelCancellationCurrentIndex(int index){
    parcelCancellationCauseCurrentIndex = index;
  }

}