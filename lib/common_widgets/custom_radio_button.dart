import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class CustomRadioButton extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;
  final int length ;
  final int index ;

  const CustomRadioButton({super.key,
    required this.text,
    required this.isSelected,
    required this.onTap,
    required this.index,
    required this.length
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          borderRadius: length == 1 ? BorderRadius.circular(10) :
          (length >1 && index == 0) ?
          const  BorderRadius.only(topLeft: Radius.circular(10),topRight: Radius.circular(10)) :
          (length >1 && index == length-1) ?
          const BorderRadius.only(bottomLeft: Radius.circular(10),bottomRight: Radius.circular(10)) : null,
          color: isSelected ? Theme.of(context).primaryColor.withValues(alpha:0.25) : Colors.transparent,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
          isSelected ?
          Container(
            decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(50)
            ),
            child: const Icon(Icons.check, color: AppColors.secondary,size: 16),
          ) :
          Container(
            height: 16,width: 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: Theme.of(context).hintColor),
            ),
            child: const SizedBox(),
          ),
          const SizedBox(width: Dimensions.paddingSizeSeven),

          Expanded(child: Text(
            text,
            style: TextStyle(
              color: !isSelected ? Theme.of(context).hintColor : Theme.of(context).textTheme.bodyMedium?.color,
              fontWeight: FontWeight.w400,fontSize: Dimensions.fontSizeDefault,
            ),
          )),
        ]),
      ),
    );
  }
}