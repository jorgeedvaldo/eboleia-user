import 'package:country_code_picker/country_code_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/verification_from_enum.dart';
import 'package:ride_sharing_user_app/features/auth/domain/models/social_log_in_body.dart';
import 'package:ride_sharing_user_app/features/auth/screens/otp_log_in_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/password_login_screen.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/settings/domain/html_enum_types.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_up_screen.dart';
import 'package:ride_sharing_user_app/features/settings/screens/policy_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {

  @override
  void initState() {
    super.initState();

    if(Get.find<AuthController>().getLoginCountryCode().isNotEmpty) {
      Get.find<AuthController>().countryDialCode = Get.find<AuthController>().getLoginCountryCode();
    }else if(Get.find<ConfigController>().config!.countryCode != null){
      Get.find<AuthController>().countryDialCode = CountryCode.fromCountryCode(Get.find<ConfigController>().config!.countryCode!).dialCode!;

    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (res, val) async {
        Get.find<BottomMenuController>().exitApp();
        return;
      },
      child: SafeArea(top: false, child: Scaffold(
        backgroundColor: Theme.of(context).canvasColor,
        body: GetBuilder<AuthController>(builder: (authController) {
          return Center(child: SingleChildScrollView(child: Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Column(children: [
              Center(child: Image.asset(Images.logoWithName, height: 75, width: 200)),
              const SizedBox(height: Dimensions.paddingSizeExtraLarge),

              Text(
                'ready_to_ride'.tr,
                style: textBold.copyWith(fontSize: Dimensions.fontSizeTwenty),
              ),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              Text(
                'log_in_message'.tr,
                style: textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),fontSize: Dimensions.fontSizeSmall),
                maxLines: 2,textAlign: TextAlign.center,
              ),
              const SizedBox(height: Dimensions.paddingSizeSignUp),

              if(Get.find<ConfigController>().config?.customerLoginOptions?.manualLogin ?? false)
                ButtonWidget(
                  showBorder: true,
                  borderWidth: 1,
                  buttonText: 'password_login'.tr,
                  onPressed: () => Get.to(() => const PasswordLoginScreen()),
                  radius: 50,
                ),

              if(Get.find<ConfigController>().config?.customerLoginOptions?.otpLogin ?? false)...[

                if(Get.find<ConfigController>().config?.customerLoginOptions?.manualLogin ?? false)
                  Row(children: [
                    const Expanded(child: Divider(thickness: .125)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall,vertical: 8),
                      child: Text('or'.tr ,style: textRegular.copyWith(color: Theme.of(context).hintColor),),
                    ),
                    const Expanded(child: Divider(thickness: .125,)),
                  ]),

                ButtonWidget(
                  borderWidth: 1,
                  backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.3),
                  textColor: Theme.of(context).textTheme.bodyMedium?.color,
                  buttonText: 'otp_login'.tr,
                  onPressed: () => Get.to(() => const OtpLoginScreen(from: VerificationForm.login)),
                  radius: 50,
                ),

                if(!(Get.find<ConfigController>().config?.customerLoginOptions?.socialMediaLogin ?? false))
                  const SizedBox(height: Dimensions.paddingSizeDefault),
              ],

              if(Get.find<ConfigController>().config?.customerLoginOptions?.socialMediaLogin ?? false)...[

                if((Get.find<ConfigController>().config?.customerLoginOptions?.manualLogin ?? false) || (Get.find<ConfigController>().config?.customerLoginOptions?.otpLogin ?? false))
                  Row(children: [
                    const Expanded(child: Divider(thickness: .125)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall,vertical: 8),
                      child: Text('or_sign_in_with'.tr ,style: textRegular.copyWith(color: Theme.of(context).hintColor),),
                    ),
                    const Expanded(child: Divider(thickness: .125,)),
                  ]),

                if((Get.find<ConfigController>().config?.customerLoginOptions?.socialLogin?.apple ?? false) && GetPlatform.isIOS)...[
                  ButtonWidget(
                    borderWidth: 1,
                    backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.3),
                    textColor: Theme.of(context).textTheme.bodyMedium?.color,
                    buttonText: 'apple'.tr,
                    imageIcon: Images.appleLogo,
                    onPressed: ()=> _onTap(socialLoginType: SocialLoginType.apple),
                    radius: 50,
                  ),
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                ],

                if(Get.find<ConfigController>().config?.customerLoginOptions?.socialLogin?.google ?? false)...[
                  ButtonWidget(
                    borderWidth: 1,
                    backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.3),
                    textColor: Theme.of(context).textTheme.bodyMedium?.color,
                    buttonText: 'google'.tr,
                    imageIcon: Images.googleLogo,
                    onPressed: ()=> _onTap(socialLoginType: SocialLoginType.google),
                    radius: 50,
                  ),
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                ],

                if(Get.find<ConfigController>().config?.customerLoginOptions?.socialLogin?.facebook ?? false)...[
                  ButtonWidget(
                    borderWidth: 1,
                    backgroundColor: Theme.of(context).hintColor.withValues(alpha: 0.3),
                    textColor: Theme.of(context).textTheme.bodyMedium?.color,
                    buttonText: 'facebook'.tr,
                    imageIcon: Images.facebookLogo,
                    onPressed: ()=> _onTap(socialLoginType: SocialLoginType.facebook),
                    radius: 50,
                  ),
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                ],

              ],

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text('${'do_not_have_an_account'.tr} ',
                    style: textMedium.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).hintColor,
                    ),
                  )),

                  TextButton(
                    onPressed: () {
                      Get.to(() => const SignUpScreen());
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50,30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    ),
                    child: Text('sign_up'.tr, style: textMedium.copyWith(
                        color: Theme.of(context).accentTextColor,
                        fontSize: Dimensions.fontSizeSmall,
                        decoration: TextDecoration.underline,
                        decorationColor: Theme.of(context).accentTextColor
                    )),
                  )
                ],
              ),
              SizedBox(height: Dimensions.paddingSizeLarge),

              InkWell(
                onTap: ()=> Get.to(() => PolicyScreen(htmlType: HtmlType.termsAndConditions, image: Get.find<ConfigController>().config?.termsAndConditions?.image??'',)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                        "terms_and_condition".tr, style: textMedium.copyWith(
                        color: Theme.of(context).accentTextColor,
                        fontSize: Dimensions.fontSizeSmall
                    )),
                  ],
                ),
              ),
            ]),
          )));
        }),
      )),
    );
  }

  Future<void> _onTap ({required SocialLoginType socialLoginType}) async {

    if(socialLoginType == SocialLoginType.google){

      final SocialLogInBody? socialLoginModel = await Get.find<AuthController>().googleLogin();


      if(socialLoginModel != null) {
        Get.find<AuthController>().loginWithSocialMedia(
          socialLoginModel
        );
      }
    }

    else if(socialLoginType == SocialLoginType.facebook){
      final SocialLogInBody? socialLoginModel =  await Get.find<AuthController>().facebookLogin();

      if(socialLoginModel != null) {
        Get.find<AuthController>().loginWithSocialMedia(socialLoginModel);
      }
    } else if(socialLoginType == SocialLoginType.apple){
      final credential = await SignInWithApple.getAppleIDCredential(scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ]);

      Get.find<AuthController>().loginWithSocialMedia(SocialLogInBody(
          email: credential.email, token: credential.authorizationCode, uniqueId: credential.authorizationCode, medium: "apple",
          userName: credential.givenName ?? credential.familyName
      ));
    }
  }
}
