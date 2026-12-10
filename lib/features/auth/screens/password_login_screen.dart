import 'package:country_code_picker/country_code_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_text_field.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/verification_from_enum.dart';
import 'package:ride_sharing_user_app/features/auth/screens/forgot_password_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_in_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class PasswordLoginScreen extends StatefulWidget {
  const PasswordLoginScreen({super.key});

  @override
  State<PasswordLoginScreen> createState() => _PasswordLoginScreenState();
}

class _PasswordLoginScreenState extends State<PasswordLoginScreen> {
  TextEditingController passwordController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  FocusNode phoneNode = FocusNode();
  FocusNode passwordNode = FocusNode();


  @override
  void initState() {
    final AuthController authController = Get.find<AuthController>();
    final String? businessCountry = Get.find<ConfigController>().config?.countryCode;
    if(authController.getLoginCountryCode().isNotEmpty) {
      authController.countryDialCode = authController.getLoginCountryCode();
    }else if(businessCountry != null) {
      authController.countryDialCode = CountryCode.fromCountryCode(businessCountry).dialCode ?? authController.countryDialCode;
    }

    if(Get.find<AuthController>().getUserNumber().isNotEmpty) {
      phoneController.text =  Get.find<AuthController>().getUserNumber();
    }
    passwordController.text = Get.find<AuthController>().getUserPassword();

    if(passwordController.text.isNotEmpty) {
      Get.find<AuthController>().setRememberMe();
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).cardColor,
      body: GetBuilder<AuthController>(builder: (authController){
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: Dimensions.paddingSizeSignUp),

          IconButton(tooltip: 'back'.tr,
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.canPop(context) ? Get.back() : Get.offAll(()=> const SignInScreen()),
            ),

          Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  'login_with_password'.tr,
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeTwenty),
                ),
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                Text(
                  'enter_your_mobile_and_Password'.tr,
                  style: textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),fontSize: Dimensions.fontSizeSmall),
                  maxLines: 2,textAlign: TextAlign.center,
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
                      inputType: TextInputType.phone,
                      countryDialCode: authController.countryDialCode,
                      controller: phoneController,
                      focusNode: phoneNode,
                      nextFocus: passwordNode,
                      inputAction: TextInputAction.next,
                      onCountryChanged: (CountryCode countryCode) {
                        authController.countryDialCode = countryCode.dialCode!;
                        authController.setCountryCode(countryCode.dialCode!);
                        FocusScope.of(context).requestFocus(phoneNode);
                      },
                      autoFocus: phoneController.text.isEmpty,
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSmall),

                    CustomTextField(
                      hintText: 'enter_password'.tr,
                      inputType: TextInputType.text,
                      prefixIcon: Images.lock,
                      inputAction: TextInputAction.done,
                      isPassword: true,
                      controller: passwordController,
                      focusNode: passwordNode,
                    ),

                    Row(children: [
                      Padding(
                        padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                        child: InkWell(
                          onTap: () => authController.toggleRememberMe(),
                          child: Row(children: [
                            SizedBox(width: 20.0, child: Checkbox(
                              checkColor: Theme.of(context).primaryColor,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                              activeColor: Theme.of(context).primaryColor.withValues(alpha:.125),
                              value: authController.isActiveRememberMe,
                              side: BorderSide(color: Theme.of(context).hintColor.withValues(alpha: 0.3)),
                              onChanged: (bool? isChecked) => authController.toggleRememberMe(),
                            )),
                            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                            Text(
                              'remember_me'.tr,
                              style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                            ),
                          ]),
                        ),
                      ),

                      const Spacer(),

                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () {
                            Get.to(() => const ForgotPasswordScreen(from: VerificationForm.resetPassword));
                          },
                          child: Text('forgot_password'.tr, style: textRegular.copyWith(
                            fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).accentTextColor,
                          )),
                        ),
                      ),
                    ]),

                    authController.isLoading ?
                    Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0)) :
                    ButtonWidget(
                      buttonText: 'log_in'.tr,
                      onPressed: () {
                        String phone = phoneController.text.trim();
                        String password = passwordController.text.trim();

                        if(phone.isEmpty){
                          showCustomSnackBar('phone_number_is_required'.tr);
                          FocusScope.of(context).requestFocus(phoneNode);
                        }else if(!GetUtils.isPhoneNumber(authController.countryDialCode + phone)) {
                          showCustomSnackBar('phone_number_is_not_valid'.tr);
                          FocusScope.of(context).requestFocus(phoneNode);
                        }else if(password.isEmpty) {
                          showCustomSnackBar('password_is_required'.tr);
                          FocusScope.of(context).requestFocus(passwordNode);
                        }else if(password.length < 8) {
                          showCustomSnackBar('minimum_password_length_is_8'.tr);
                        }else {
                          authController.login(authController.countryDialCode, phone, password);
                        }
                      },
                      radius: 50,
                    ),
                  ]),
                )
              ]),
            ),
        ]);
      }),
    );
  }
}
