import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class HomeTabBarWidget extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  const HomeTabBarWidget({super.key, required this.selectedIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tabs = ['ride'.tr, 'parcel'.tr];

    return Row(children: List.generate(tabs.length, (index) {
      final bool isSelected = selectedIndex == index;

      return Expanded(child: InkWell(
        onTap: () => onChanged(index),
        child: Container(
          height: 52, alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).cardColor : Colors.transparent,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: isSelected ? [BoxShadow(
              color: Colors.black.withValues(alpha: 0.1), offset: const Offset(0, -2), blurRadius: 4,
            )] : null,
          ),
          child: Text(tabs[index],
            style: (isSelected ? textBold : textRegular).copyWith(
              fontSize: 16, color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
      ));
    }));
  }
}
