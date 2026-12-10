import 'package:material_ui/material_ui.dart';

class NavigationModel {
  String name;
  String activeIcon;
  String inactiveIcon;
  IconData icon;
  IconData selectedIcon;
  Widget screen;

  NavigationModel({required this.name, required this.activeIcon, required this.inactiveIcon,
    this.icon = Icons.circle_outlined, this.selectedIcon = Icons.circle, required this.screen});
}
