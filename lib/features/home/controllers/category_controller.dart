import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/coupon/controllers/coupon_controller.dart';
import 'package:ride_sharing_user_app/features/home/domain/models/categoty_model.dart';
import 'package:ride_sharing_user_app/features/home/domain/repositories/category_repo.dart';


class CategoryController extends GetxController implements GetxService{
  final CategoryRepo categoryRepo;
  CategoryController({required this.categoryRepo});

  String couponFilterCategory = '';
  List<Category>? allCategoryList;
  List<Category>? couponCategory;
  List<Category>? tripWiseCategoryList;
  bool isLoading = false;

  Future<void> getAllCategoryList() async {
    Response? response = await categoryRepo.getCategoryList();
    if(response!.statusCode == 200 && response.body['data'] != null) {
      allCategoryList = [];
      couponCategory = [];
      allCategoryList!.addAll(CategoryModel.fromJson(response.body).data!);
    }else{
      ApiChecker.checkApi(response);
    }

    update();

    couponCategory?.addAll((allCategoryList ?? []).where((category) => category.isCategory == true));
  }

  Future<void> getTripWiseCategoryList(String rideType) async {
    Response? response = await categoryRepo.getTripWiseCategoryList(rideType);
    if(response!.statusCode == 200 && response.body['data'] != null) {
      tripWiseCategoryList = [];
      tripWiseCategoryList!.addAll(CategoryModel.fromJson(response.body).data!);
    }else{
      ApiChecker.checkApi(response);
    }
    update();
  }


  void setCouponFilterIndex(String categoryId, {bool isUpdate= true}){
    couponFilterCategory = categoryId;
    Get.find<CouponController>().getCouponList(1, isUpdate: isUpdate);

    if(isUpdate){
      update();
    }
  }

}
