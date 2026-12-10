import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/maps/maps_availability.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/map/widget/custom_icon_card.dart';
import 'package:ride_sharing_user_app/features/map/widget/discount_coupon_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/map/widget/map_info_window_widget.dart';
import 'package:ride_sharing_user_app/features/map/widget/verify_and_driver_near_by_toster_widget.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/safety_alert_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/parcel_expendable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/ride/widgets/ride_expendable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/map/widget/share_location_bottom_sheet.dart';


import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
enum MapScreenType{ride, splash, parcel, location}

class MapScreen extends StatefulWidget {
  final MapScreenType fromScreen;
  final bool isShowCurrentPosition;
  const MapScreen({super.key, required this.fromScreen, this.isShowCurrentPosition = true});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver{
  GoogleMapController? _mapController;
  /// True while a finger is on the map, so a camera move that starts then is the user's.
  bool _pointerOnMap = false;
  GlobalKey<ExpandableBottomSheetState> key = GlobalKey<ExpandableBottomSheetState>();

  /// Live MapScreen instances, oldest first. Only the newest one handles resume
  /// so a stacked second MapScreen never doubles the refresh work.
  static final List<_MapScreenState> _instances = [];

  /// Built once and reused, so rebuilding the app bar or the sheet never
  /// rebuilds the GoogleMap; the map layer listens to its own builder id.
  /// Reset when an inherited dependency (e.g. Theme) changes.
  Widget? _mapBackground;
  Widget? _sheetLayer;

  @override
  void initState() {
    super.initState();
    _instances.add(this);
    WidgetsBinding.instance.addObserver(this);
    Get.find<MapController>().setContainerHeight((widget.fromScreen == MapScreenType.parcel) ? 200 : 260, false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mapBackground = null;
    _sheetLayer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if(state == AppLifecycleState.resumed && _isResumeOwner()){
      _setMapCurrentRoutes();
    }
  }

  bool _isResumeOwner() {
    if(!mounted || _instances.isEmpty || _instances.last != this) {
      return false;
    }
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if(route == null || !route.isActive) {
      return false;
    }
    // Current, or only a dialog / bottom sheet is open on top of this page.
    return route.isCurrent || (route.settings.name != null && Get.currentRoute == route.settings.name);
  }

  @override
  void dispose() {
    _instances.remove(this);
    WidgetsBinding.instance.removeObserver(this);
    // The GoogleMap widget disposes its own controller; only drop the shared reference.
    Get.find<MapController>().releaseMapController(_mapController);
    _mapController = null;
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: PopScope(
        canPop: Navigator.canPop(context),
        onPopInvokedWithResult: (didPop, value){
          if(didPop){
            Future.delayed(const Duration(milliseconds: 500)).then((onValue){
              if(Get.find<RideController>().currentRideState.name == AppConstants.findingRider ||
                  Get.find<ParcelController>().currentParcelState.name == AppConstants.findingRider){
                Get.offAll(()=> const DashboardScreen());
              }
            });

          }else{
            Get.offAll(()=> const DashboardScreen());
          }
        },
        child: Scaffold(resizeToAvoidBottomInset: false,
          body: Stack(children: [
            // Rebuilds only the app bar: [_sheetLayer] is the same instance every time.
            GetBuilder<RideController>(builder: (rideController){
              return BodyWidget(topMargin: 0,
                appBar: AppBarWidget(
                  title: widget.fromScreen == MapScreenType.parcel ? 'your_parcel'.tr : _getAppbarTitle(rideController),
                  subTitle: widget.fromScreen == MapScreenType.parcel ? null : rideController.isDetailsLoading ? 'refreshing_data'.tr : _getAppbarSubTitle(rideController),
                  centerTitle: true,
                  onBackPressed: () {
                    if(Navigator.canPop(context)) {
                      if(Get.find<RideController>().currentRideState.name == AppConstants.findingRider ||
                          Get.find<ParcelController>().currentParcelState.name == AppConstants.findingRider){
                        Get.offAll(()=> const DashboardScreen());
                      }else{
                        Get.back();
                      }

                    }else {
                      Get.offAll(()=> const DashboardScreen());
                    }
                  },
                ),
                body: _sheetLayer ??= _buildSheetLayer(),
              );
            }),

            widget.fromScreen == MapScreenType.location ?
            Positioned(
              child: Align(alignment: Alignment.bottomCenter,
                child: SizedBox(height: 78, child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: ButtonWidget(buttonText: 'set_location'.tr, onPressed: () => Get.back()),
                )),
              ),
            ) :
            const SizedBox(),

          ]),
        ),
      ),
    );
  }

  /// The ExpandableBottomSheet re-measures its content only when it rebuilds,
  /// so it keeps listening to RideController (state changes alter the sheet
  /// height) and to MapController's sheet id (notifyMapController). The map
  /// background is a cached instance and is not rebuilt by this builder.
  Widget _buildSheetLayer() {
    return Builder(builder: (sheetContext) {
      final double keyboardInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      return GetBuilder<RideController>(builder: (_) {
        return GetBuilder<MapController>(id: MapController.mapSheetId, builder: (mapController) {
          return ExpandableBottomSheet(key: key,
            background: _mapBackground ??= _buildMapBackground(),
            persistentContentHeight: mapController.sheetHeight,

            expandableContent: Column(mainAxisSize: MainAxisSize.min, children: [
              widget.fromScreen == MapScreenType.parcel ?
              ParcelExpendableBottomSheet(expandableKey: key) :
              (widget.fromScreen == MapScreenType.ride || widget.fromScreen == MapScreenType.splash) ?
              RideExpendableBottomSheet(expandableKey: key) :
              const SizedBox(),
              SizedBox(height: keyboardInset),

            ]),
          );
        });
      });
    });
  }

  Widget _buildMapBackground() {
    return Stack(children: [
      GetBuilder<MapController>(id: MapController.mapLayerId, builder: (mapController) {
        return Padding(
          padding: EdgeInsets.only(bottom: mapController.sheetHeight - 20),
          child: Listener(
            onPointerDown: (_) => _pointerOnMap = true,
            onPointerUp: (_) => _pointerOnMap = false,
            onPointerCancel: (_) => _pointerOnMap = false,
            child: MapsGuard(child: GoogleMap(
              // The sheet overlaps the bottom 20 px of the map; keep fitted routes clear of it.
              padding: const EdgeInsets.only(bottom: 20),
              style: Get.isDarkMode ?
              Get.find<ThemeController>().darkMap : Get.find<ThemeController>().lightMap,
              initialCameraPosition:  CameraPosition(
                target: _pickupLatLng() ?? Get.find<LocationController>().initialPosition,
                zoom: 16,
              ),
              onMapCreated: (GoogleMapController controller) {
                final RideController rideController = Get.find<RideController>();
                _mapController = controller;
                mapController.setMapController(controller);
                if(
                rideController.currentRideState.name == AppConstants.findingRider ||
                    rideController.currentRideState.name == AppConstants.riseFare
                ){
                  mapController.initializeData();
                  final LatLng? pickup = _pickupLatLng();
                  if(pickup != null) {
                    mapController.setOwnCurrentLocation(pickup);
                  }
                }else if(rideController.currentRideState.name == AppConstants.initial){
                  mapController.getPolyline();
                }else if(rideController.currentRideState.name == AppConstants.completeRide){
                  mapController.initializeData();
                }else{
                  mapController.initializeData();
                  mapController.setMarkersInitialPosition();
                  // The reset above removed the car: put it back from the last socket position, and
                  // always run the immediate get-routes (and its camera fit), even when another
                  // caller started the poll just before this map existed.
                  mapController.restoreLiveDriverMarker();
                  rideController.startLocationRecord(force: true);
                }
              },
              onCameraMoveStarted: () {
                if(_pointerOnMap) {
                  mapController.markUserCameraGesture();
                }
              },
              onCameraMove: (_) => mapController.refreshInfoWindowPosition(),
              onTap: (_) => mapController.hideInfoWindow(),
              minMaxZoomPreference: const MinMaxZoomPreference(0, AppConstants.mapZoom),
              markers: Set<Marker>.of(mapController.markers),
              polylines: Set<Polyline>.of(mapController.polylines.values),
              zoomControlsEnabled: false,
              compassEnabled: false,
              trafficEnabled: mapController.isTrafficEnable,
              indoorViewEnabled: true,
              mapToolbarEnabled: true,
            )),
          ),
        );
      }),

      const MapInfoWindowWidget(),

      VerifyAndDriverNearByToasterWidget(fromScreen: widget.fromScreen),

      if(widget.isShowCurrentPosition)
        Positioned(bottom: Get.height * 0.34, right: 0,
          child: Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: CustomIconCard(semanticLabel: 'my_location'.tr,
              icon: Images.currentLocation,
              iconColor: Theme.of(context).accentTextColor,
              onTap: () async {
                final MapController mapController = Get.find<MapController>();
                mapController.markUserCameraGesture();
                // One GPS fix and one camera animate: no zone/geocode calls, pickup field untouched.
                await Get.find<LocationController>().getCurrentPosition(mapController: _mapController);
              },
            ),
          ),
        ),

      Positioned(bottom: Get.height * 0.40, right:0,
        child: Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: GetBuilder<MapController>(id: MapController.mapControlsId, builder: (mapController) {
              return CustomIconCard(semanticLabel: 'traffic'.tr,
                icon: mapController.isTrafficEnable ?
                Images.trafficOnlineIcon : Images.trafficOfflineIcon,
                iconColor: mapController.isTrafficEnable ?
                Theme.of(context).colorScheme.secondaryContainer : Theme.of(context).hintColor,
                onTap: () => mapController.toggleTrafficView(),
              );
            })
        ),
      ),

      // Ride-state dependent overlay buttons; rebuilding these does not touch the map.
      Positioned.fill(child: GetBuilder<RideController>(builder: (rideController) {
        return Stack(children: [
          if(_isShowCouponButton(rideController))
            Positioned(
                bottom: Get.height * 0.52, right:0,
                child: Align(
                    alignment: AlignmentDirectional.bottomEnd,
                    child: CustomIconCard(semanticLabel: 'offers'.tr,
                      icon: Images.offerMapIcon,iconColor: Theme.of(context).colorScheme.inverseSurface,
                      onTap: (){
                        Get.materialBottomSheet(
                          const DiscountAndCouponBottomSheet(),
                          backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                        );
                      },
                    )
                )
            ),

          if(_isLocationShareEnable(widget.fromScreen))
            Positioned(bottom: Get.height * 0.46, right:0,
              child: Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: CustomIconCard(semanticLabel: 'share_location'.tr,
                    icon: Images.shareLocation,
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Theme.of(context).cardColor,
                        isScrollControlled: true,
                        builder: (context) => const ShareLocationBottomSheet(),
                      );
                    },
                  )
              ),
            ),

          if(_isSafetyFeatureActive())
            Positioned(bottom: _isLocationShareEnable(widget.fromScreen) ? Get.height * 0.52 : Get.height * 0.46, right:0,
                child: Align(
                    alignment: AlignmentDirectional.bottomEnd,
                    child: JustTheTooltip(
                      backgroundColor: Get.isDarkMode ?
                      Theme.of(context).primaryColor :
                      Theme.of(context).textTheme.bodyMedium!.color,
                      controller: rideController.justTheController,
                      preferredDirection: AxisDirection.right,
                      tailLength: 10,
                      tailBaseWidth: 20,
                      content: Container(width: 130,
                        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                        child: Text(
                          'safety_alert_sent'.tr,
                          style: textRegular.copyWith(
                            color: AppColors.secondary, fontSize: Dimensions.fontSizeSmall,
                          ),
                        ),
                      ),
                      child: GetBuilder<SafetyAlertController>(builder: (safetyAlertController){
                        return CustomIconCard(semanticLabel: 'safety'.tr,
                          icon: safetyAlertController.currentState == SafetyAlertState.afterSendAlert ?
                          Images.shieldCheckIcon :
                          Images.safelyShieldIcon2,
                          backGroundColor: safetyAlertController.currentState == SafetyAlertState.afterSendAlert ?
                          Colors.red : null,
                          onTap: (){
                            Get.materialBottomSheet(
                              isScrollControlled: true,
                              const SafetyAlertBottomSheetWidget(),
                              backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                            );
                          },
                        );
                      }),
                    )
                )

            ),
        ]);
      })),
    ]);
  }

  LatLng? _pickupLatLng() {
    final List<double>? coordinates = Get.find<RideController>().tripDetails?.pickupCoordinates?.coordinates;
    if(coordinates == null || coordinates.length < 2) {
      return null;
    }
    return LatLng(coordinates[1], coordinates[0]);
  }

  bool _isSafetyFeatureActive(){
    return ((Get.find<ConfigController>().config?.safetyFeatureStatus ?? false) &&
    (Get.find<RideController>().currentRideState.name == AppConstants.ongoingRide) &&
        Get.find<RideController>().tripDetails?.type != AppConstants.parcel) ? true : false;
  }

  String _getAppbarTitle(RideController rideController){
    if(rideController.currentRideState == RideState.initial){
      return 'chose_a_vehicle'.tr;
    }else if(rideController.currentRideState == RideState.outForPickup || rideController.currentRideState == RideState.otpSent){
      return 'oth_the_way_to_pickup'.tr;
    }else if(rideController.currentRideState == RideState.ongoingRide){
      return 'ongoing'.tr;
    }else if(rideController.currentRideState == RideState.riseFare){
      return 'rise_fare'.tr;
    }else if(rideController.currentRideState == RideState.findingRider){
      return 'finding_rider'.tr;
    }else{
      return 'your_trip'.tr;
    }
  }

  String? _getAppbarSubTitle(RideController rideController){
    if(rideController.currentRideState == RideState.ongoingRide || rideController.currentRideState == RideState.outForPickup || rideController.currentRideState == RideState.otpSent){
      return '${rideController.tripDetails?.type == AppConstants.parcel ? 'parcel'.tr : 'trip'.tr} #${rideController.tripDetails?.refId}';
    }else{
      return null;
    }
  }

  bool _isLocationShareEnable(MapScreenType fromScreen){
    return (fromScreen == MapScreenType.parcel ? Get.find<ParcelController>().currentParcelState == ParcelDeliveryState.parcelOngoing : Get.find<RideController>().currentRideState == RideState.ongoingRide) &&
        (Get.find<ConfigController>().config?.isRealTimeLocationShareEnable ?? false) && Get.find<RideController>().tripDetails?.customerLocationUrl != null;
  }
}

bool _isShowCouponButton(RideController rideController){
  if((rideController.tripDetails?.type == AppConstants.parcel) && Get.find<ParcelController>().currentParcelState == ParcelDeliveryState.initial){
    return true;
  }else if((rideController.tripDetails?.type != AppConstants.parcel) && rideController.currentRideState == RideState.initial){
    return true;
  }else{
    return false;
  }
}

void _setMapCurrentRoutes(){
  RideController rideController = Get.find<RideController>();
  MapController mapController = Get.find<MapController>();

  // The active trip, never a trip a TripDetailsScreen is showing (currentTripDetails).
  final String? tripId = rideController.tripDetails?.id;
  if(tripId == null) {
    return;
  }

  rideController.getRideDetails(tripId).then((value) async {
    final trip = rideController.tripDetails;
    if (value.statusCode == 200 && trip != null && trip.id == tripId) {
      // Pusher and FCM may already have handled this status; only the first one navigates.
      // The details/route refresh above and below still runs on every resume.
      final String? statusKey = _tripStatusKey(trip.currentStatus);
      final bool canNavigate = statusKey == null || rideController.applyTripStatus(trip.id, statusKey);
      // A completed trip must never leave the user on MapScreen, even when another path
      // already applied the status but did not get off this screen (e.g. its fare failed).
      final bool isStuckOnCompletedTrip = trip.currentStatus == AppConstants.completed
          && Get.currentRoute == '/MapScreen';

      if(trip.type == AppConstants.parcel){
        if(trip.currentStatus == AppConstants.pending){
          Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.findingRider);
          mapController.getPolyline();

        }else if(trip.currentStatus == AppConstants.accepted){
          Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.otpSent);
          // Pins only (no camera move); the driver route and the single re-fit come from startLocationRecord.
          mapController.setMarkersInitialPosition();
          rideController.startLocationRecord();

        }else if(trip.currentStatus == AppConstants.ongoing){
          Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.parcelOngoing);
          // Pins only (no camera move); the driver route and the single re-fit come from startLocationRecord.
          mapController.setMarkersInitialPosition();
          rideController.startLocationRecord();
          if(canNavigate && trip.parcelInformation?.payer == AppConstants.sender &&
              trip.paymentStatus == 'unpaid'){
            // Open PaymentScreen only once the final fare is loaded.
            final Response fareResponse = await rideController.getFinalFare(tripId);
            if(fareResponse.statusCode == 200) {
              Get.off(()=>const PaymentScreen(fromParcel: true));
            }else if(statusKey != null) {
              rideController.resetTripStatus(tripId, statusKey);
            }
          }

        }else if(canNavigate || isStuckOnCompletedTrip){

          Get.offAll(()=> const DashboardScreen());
        }

      }else{
        if(trip.currentStatus == AppConstants.pending){
          rideController.updateRideCurrentState(RideState.findingRider);
          mapController.getPolyline();

        }else if(trip.currentStatus == AppConstants.outForPickup){
          rideController.updateRideCurrentState(RideState.outForPickup);
          // Pins only (no camera move); the driver route and the single re-fit come from startLocationRecord.
          mapController.setMarkersInitialPosition();
          rideController.startLocationRecord();

        }else if(trip.currentStatus == AppConstants.ongoing){
          rideController.updateRideCurrentState(RideState.ongoingRide);
          // Pins only (no camera move); the driver route and the single re-fit come from startLocationRecord.
          mapController.setMarkersInitialPosition();
          rideController.startLocationRecord();

        }else if(!canNavigate && !isStuckOnCompletedTrip){
          return;
        }else if((trip.currentStatus == AppConstants.completed && trip.paymentStatus == AppConstants.unPaid)
            || (trip.currentStatus == AppConstants.cancelled && trip.paymentStatus == AppConstants.unPaid &&
                (trip.paidFare ?? 0) > 0)){
          // Open PaymentScreen only once the final fare is loaded.
          final Response fareResponse = await rideController.getFinalFare(tripId);
          if(fareResponse.statusCode == 200) {
            Get.off(()=>const PaymentScreen(fromParcel: false));
          }else if(statusKey != null) {
            rideController.resetTripStatus(tripId, statusKey);
          }
        } else{
          Get.offAll(()=> const DashboardScreen());
        }
      }
    }
  });
}

/// Maps a trip's current status to the shared [PusherHelper] status key used by
/// [RideController.applyTripStatus]; null for statuses that have no shared key.
String? _tripStatusKey(String? currentStatus) {
  if(currentStatus == AppConstants.outForPickup) {
    return PusherHelper.statusOutForPickup;
  }else if(currentStatus == AppConstants.accepted) {
    return PusherHelper.statusAccepted;
  }else if(currentStatus == AppConstants.ongoing) {
    return PusherHelper.statusStarted;
  }else if(currentStatus == AppConstants.completed) {
    return PusherHelper.statusCompleted;
  }
  return null;
}
