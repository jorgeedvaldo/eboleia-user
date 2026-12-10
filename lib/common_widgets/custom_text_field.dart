import 'package:country_code_picker/country_code_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/country_picker_widget.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_theme.dart';

class CustomTextField extends StatefulWidget {
  final String? hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final TextInputType inputType;
  final TextInputAction inputAction;
  final bool isPassword;
  final bool isAmount;
  final Function(String text)? onChanged;
  final bool isEnabled;
  final int maxLines;
  final TextCapitalization capitalization;
  final double borderRadius;
  final String? prefixIcon;
  final String? suffixIcon;
  final bool showBorder;
  final String? countryDialCode;
  final double prefixHeight;
  final Color? fillColor;
  final bool prefix;
  final bool isCodePicker;
  final bool isCodePickerFillColor;
  final bool suffix;
  final Color? textColor;
  final Function()? onPressedSuffix;
  final Function(CountryCode countryCode)? onCountryChanged;
  final String? errorText;
  final Function()? onTap;
  final bool read;
  final Color? focusBorderColor;
  final bool autoFocus;
  final Color? prefixIconColor;
  final Color? prefixBackgroundColor;
  final TextAlign? textAlignment;
  final EdgeInsets? contentPadding;
  final int? maxLength;


  const CustomTextField({
    super.key,
    this.hintText = 'Write something...',
    this.controller,
    this.focusNode,
    this.nextFocus,
    this.isEnabled = true,
    this.inputType = TextInputType.text,
    this.inputAction = TextInputAction.next,
    this.maxLines = 1,
    this.onChanged,
    this.prefixIcon,
    this.capitalization = TextCapitalization.none,
    this.isPassword = false,
    this.isAmount = false,
    this.borderRadius = AppRadius.field,
    this.showBorder = true,
    this.prefixHeight = 50,
    this.countryDialCode,
    this.onCountryChanged,
    this.fillColor,
    this.prefix=true,
    this.suffix=true,
    this.suffixIcon,
    this.onPressedSuffix,
    this.textColor,
    this.errorText,
    this.onTap,
    this.read = false,
    this.isCodePicker = false,
    this.isCodePickerFillColor = true,
    this.focusBorderColor,
    this.autoFocus = false,
    this.prefixIconColor,
    this.textAlignment,
    this.prefixBackgroundColor,
    this.contentPadding,
    this.maxLength
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _obscureText = true;
  bool _validate = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      textAlign: widget.textAlignment ?? TextAlign.start,
      maxLines: widget.maxLines,
      controller: widget.controller,
      focusNode: widget.focusNode,
      style: textMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: widget.textColor ?? Theme.of(context).textTheme.bodyMedium?.color),
      textInputAction: widget.inputAction,
      keyboardType: (widget.isAmount || widget.inputType == TextInputType.phone)
          ? const TextInputType.numberWithOptions(signed: false, decimal: true)
          : widget.inputType,
      cursorColor: Theme.of(context).accentTextColor,
      textCapitalization: widget.capitalization,
      enabled: widget.isEnabled,
      autofocus: widget.autoFocus,
      textAlignVertical: TextAlignVertical.center,
      autofillHints: widget.inputType == TextInputType.name ? [AutofillHints.name]
          : widget.inputType == TextInputType.emailAddress ? [AutofillHints.email]
          : widget.inputType == TextInputType.phone ? [AutofillHints.telephoneNumber]
          : widget.inputType == TextInputType.streetAddress ? [AutofillHints.fullStreetAddress]
          : widget.inputType == TextInputType.url ? [AutofillHints.url]
          : widget.inputType == TextInputType.visiblePassword ? [AutofillHints.password] : null,
      obscureText: widget.isPassword ? _obscureText : false,
      inputFormatters: widget.inputType == TextInputType.phone
          ? <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))]
          : widget.isAmount ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))] : null,
      decoration: InputDecoration(
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide:  BorderSide(
            width: 1,
            color: widget.showBorder ? Theme.of(context).dividerColor : Colors.transparent,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide:  BorderSide(width: 1, color: Theme.of(context).dividerColor.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide:  BorderSide(width: 1.6, color: widget.focusBorderColor ?? AppColors.primary),
        ),
        hintText: widget.hintText,
        fillColor: widget.fillColor ?? (widget.isEnabled ? Theme.of(context).cardColor : Theme.of(context).colorScheme.surface),
        hintStyle: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).hintColor),
        filled: true,
        contentPadding: widget.contentPadding ?? EdgeInsets.symmetric(
          horizontal: widget.prefix ? Dimensions.paddingSizeExtraSmall : Dimensions.paddingSizeDefault,
          vertical: AppSpacing.md,
        ),
        prefixIcon:
        widget.isCodePicker
            ? SizedBox(width: Get.width * 0.27, child: Row(children: [
          Container(
            width: widget.prefixHeight, height: 50,
            decoration: BoxDecoration(
              color: widget.prefixBackgroundColor ?? Theme.of(context).hintColor.withValues(alpha:0.1),
              borderRadius: BorderRadius.only(
                topRight: Get.find<LocalizationController>().isLtr ? const Radius.circular(0) : Radius.circular(widget.borderRadius),
                bottomRight: Get.find<LocalizationController>().isLtr ? const Radius.circular(0) : Radius.circular(widget.borderRadius),
                topLeft: Get.find<LocalizationController>().isLtr ? Radius.circular(widget.borderRadius) : const Radius.circular(0),
                bottomLeft: Get.find<LocalizationController>().isLtr ? Radius.circular(widget.borderRadius) : const Radius.circular(0),
              ),
            ),
            margin:  EdgeInsetsDirectional.only(end: 10),
            padding:  EdgeInsetsDirectional.only(start: 15),
            child: Center(child: CodePickerWidget(
              flagWidth: 16,
              padding: EdgeInsets.zero,
              onChanged: widget.onCountryChanged,
              initialSelection: widget.countryDialCode,
              showDropDownButton: true,
              showCountryOnly: true,
              showOnlyCountryWhenClosed: true,
              showFlagDialog: true,
              hideMainText: true,
              showFlagMain: true,
              dialogBackgroundColor: Theme.of(context).cardColor,
              barrierColor: Get.isDarkMode?Colors.black.withValues(alpha:0.4):null,
              textStyle: textRegular.copyWith(
                fontSize: Dimensions.fontSizeDefault,
                color: Theme.of(context).textTheme.bodyMedium!.color,
              ),
            )),
          ),

          Padding(
            padding: const EdgeInsets.only(bottom: 2.0),
            child: Text(widget.countryDialCode ?? '', style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault)),
          ),
        ]))
            : widget.prefix && widget.prefixIcon != null
            ? Container(
          margin: EdgeInsetsDirectional.only(end: widget.fillColor != null ? 0 : 10),
          width: widget.prefixHeight,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: widget.prefixBackgroundColor,
            borderRadius: BorderRadius.only(
              topRight: Get.find<LocalizationController>().isLtr ? const Radius.circular(0) : Radius.circular(widget.borderRadius),
              bottomRight: Get.find<LocalizationController>().isLtr ? const Radius.circular(0) : Radius.circular(widget.borderRadius),
              topLeft: Get.find<LocalizationController>().isLtr ? Radius.circular(widget.borderRadius) : const Radius.circular(0),
              bottomLeft: Get.find<LocalizationController>().isLtr ? Radius.circular(widget.borderRadius) : const Radius.circular(0),
            ),
          ),
          child: Center(child: AppImage(
            widget.prefixIcon!, height: 20, width: 20,
            color: widget.prefixIconColor ?? Theme.of(context).textTheme.bodySmall?.color,
          )),
        )
            : null,
        suffixIcon: widget.suffixIcon != null
            ? InkWell(
          onTap: widget.onPressedSuffix,
          child: Container(
            margin: EdgeInsetsDirectional.only(end: widget.fillColor != null ? 0 : 10),
            width: 40,
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(widget.borderRadius),
                bottomLeft: Radius.circular(widget.borderRadius),
              ),
            ),
            child: Center(child: AppImage(widget.suffixIcon!, height: 20, width: 20)),
          ),
        )
            : widget.isPassword
            ? IconButton(tooltip: _obscureText ? 'show_password'.tr : 'hide_password'.tr,
          icon: Icon(
            _obscureText
                ? Icons.visibility_off
                : Icons.visibility,
            color: Theme.of(context).textTheme.bodySmall?.color,
            size: AppSpacing.iconSize,
          ),
          onPressed: _toggle,
        )
            : null,
        errorText: _validate? widget.errorText : '',
        errorStyle: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: AppColors.error),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: const BorderSide(width: 1, color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          borderSide: const BorderSide(width: 1.6, color: AppColors.error),
        ),
      ),
      onSubmitted: (text) {
        widget.nextFocus != null
            ? FocusScope.of(context).requestFocus(widget.nextFocus)
            : null;
        setState(() {
          widget.controller!.text.isEmpty ? _validate = true : _validate = false;
        });
      },
      onTap: widget.onTap,
      onChanged: widget.onChanged,
      readOnly: widget.read,
      maxLength: widget.maxLength,
    );
  }

  void _toggle() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }
}