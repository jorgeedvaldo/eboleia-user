import 'package:country_code_picker/country_code_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/verification_from_enum.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_in_screen.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/auth/screens/verification_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_text_field.dart';

class OtpLoginScreen extends StatefulWidget {
  final VerificationForm from;
  const OtpLoginScreen({super.key, required this.from});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  TextEditingController phoneController = TextEditingController();
  FocusNode phoneNode = FocusNode();
  @override
  void initState() {
    super.initState();

    Get.find<AuthController>().countryDialCode = CountryCode.fromCountryCode(Get.find<ConfigController>().config!.countryCode!).dialCode!;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        body: GetBuilder<AuthController>(builder: (authController){
          return SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: Dimensions.paddingSizeSignUp),

              IconButton(tooltip: 'back'.tr,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.canPop(context) ? Get.back() : Get.offAll(()=> const SignInScreen()),
              ),

              Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'login_with_otp'.tr,
                        style: textBold.copyWith(fontSize: Dimensions.fontSizeTwenty),
                      ),
                      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                      Text(
                        'please_enter_your_mobile_number_to_login'.tr,
                        style: textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),fontSize: Dimensions.fontSizeSmall),
                        maxLines: 2,
                      ),
                      const SizedBox(height: Dimensions.paddingSizeSignUp),

                      Container(
                        decoration: BoxDecoration(
                            color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault)
                        ),
                        padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                        child: Column(children: [
                          CustomTextField(
                            isCodePicker: true,
                            hintText: 'phone'.tr,
                            inputType: TextInputType.number,
                            countryDialCode: authController.countryDialCode,
                            controller: phoneController,
                            focusNode: phoneNode,
                            inputAction: TextInputAction.done,
                            onCountryChanged: (CountryCode countryCode){
                              authController.countryDialCode = countryCode.dialCode!;
                              authController.setCountryCode(countryCode.dialCode!);
                            },
                            autoFocus: phoneController.text.isEmpty,
                          ),
                          const SizedBox(height: Dimensions.paddingSizeLarge),

                          authController.isOtpSending ?
                          Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0)) :
                          ButtonWidget(
                            buttonText: 'get_otp'.tr,
                            onPressed: () {
                              String phone = phoneController.text.trim();

                              if(phone.isEmpty) {
                                showCustomSnackBar('enter_your_phone_number'.tr);
                                FocusScope.of(context).requestFocus(phoneNode);
                              }else if(!GetUtils.isPhoneNumber(authController.countryDialCode + phone)) {
                                showCustomSnackBar('phone_number_is_not_valid'.tr);
                              }else {
                                authController.checkOAuth(countryCode: authController.countryDialCode, number: phone).then((value){
                                  if(value.statusCode == 200){
                                    if(Get.find<ConfigController>().config?.isFirebaseOtpVerification ?? false){
                                      authController.firebaseOtpSend(authController.countryDialCode + phone, from: widget.from);
                                    }else if(Get.find<ConfigController>().config?.isSmsGateway ?? false){
                                      authController.sendOtp(authController.countryDialCode + phone).then((value) {
                                        if(value.statusCode == 200) {
                                          Get.to(() =>  VerificationScreen(
                                            number: authController.countryDialCode + phone,
                                            form: widget.from,
                                          ));
                                        }
                                      });
                                    }else{
                                      showCustomSnackBar('sms_gateway_not_integrate'.tr);
                                    }
                                  }
                                });
                              }
                            },
                            radius: 50,
                          ),
                        ]),
                      )
                    ],
                  ),
                ),
            ]),
          );
        }),
      ),
    );
  }
}
