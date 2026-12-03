import 'package:material_ui/material_ui.dart';

/// The five main sections, in the order they appear in the navigation.
enum Destination {
  home('Home', '/home', Icons.home_outlined, Icons.home),
  goals('Goals', '/goals', Icons.flag_outlined, Icons.flag),
  habits('Habits', '/habits', Icons.repeat, Icons.repeat),
  memories(
    'Memories',
    '/memories',
    Icons.photo_library_outlined,
    Icons.photo_library,
  ),
  profile('Profile', '/profile', Icons.person_outline, Icons.person);

  const Destination(this.label, this.path, this.icon, this.selectedIcon);

  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}
