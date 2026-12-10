import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
/// One row of the language picker: the language's flag (or its code in a badge when it has
/// none) and the language's native and English names.
class LanguageTile extends StatelessWidget {
  final LanguageModel language;
  final bool isSelected;
  final VoidCallback onTap;
  const LanguageTile({super.key, required this.language, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).primaryColor.withValues(alpha:0.05) : null,
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            border: isSelected ? Border.all(width: 0.5,color: Theme.of(context).primaryColor) : null,
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          child: Row(children: [
            language.imageUrl != null ?
            AppImage(language.imageUrl!, height: 26, width: 26) :
            ExcludeSemantics(child: CircleAvatar(
              radius: 14,
              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.15),
              child: FittedBox(child: Padding(
                padding: const EdgeInsets.all(Dimensions.paddingSizeThree),
                child: Text(language.languageCode.toUpperCase(),
                  style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).accentTextColor),
                  maxLines: 1,
                ),
              )),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Flexible(child: Text(language.displayName, style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault))),
          ]),
        ),
      ),
    );
  }
}
