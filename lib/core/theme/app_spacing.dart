import 'package:material_ui/material_ui.dart';

/// The 4 px spacing scale.
abstract final class AppSpacing {
  static const double micro = 4;
  static const double compact = 8;
  static const double small = 12;
  static const double standard = 16;
  static const double cardPadding = 20;
  static const double large = 24;
  static const double section = 32;
  static const double major = 40;
}

/// Corner radii, by the size of the thing being rounded.
abstract final class AppRadii {
  static const control = BorderRadius.all(Radius.circular(6));
  static const button = BorderRadius.all(Radius.circular(8));
  static const card = BorderRadius.all(Radius.circular(10));
  static const largeCard = BorderRadius.all(Radius.circular(14));
  static const hero = BorderRadius.all(Radius.circular(18));
  static const pill = BorderRadius.all(Radius.circular(999));
}

/// Fixed sizes shared by several widgets.
abstract final class AppSizes {
  /// The smallest comfortable touch target on a phone.
  static const double touchTarget = 44;
  static const double sidebar = 240;
  static const double rail = 76;
  static const double sidePanel = 300;
  static const double bottomBar = 60;
  static const double maxContent = 1080;
  static const double maxReading = 560;

  /// The vision board on a wide screen.
  static const double maxBoard = 640;
}

/// Animation timings.
abstract final class AppMotion {
  static const quick = Duration(milliseconds: 160);
  static const expand = Duration(milliseconds: 200);
  static const dialog = Duration(milliseconds: 240);
  static const curve = Curves.easeOutCubic;

  /// Returns [duration], or no time at all when the person has asked their
  /// device to reduce motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
