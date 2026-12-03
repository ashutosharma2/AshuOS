/// The three layouts AshuOS is designed for.
enum ScreenSize { mobile, tablet, desktop }

/// Where one layout hands over to the next.
abstract final class AppBreakpoints {
  /// From this width the navigation moves from the bottom to the side.
  static const double tablet = 700;

  /// From this width the side navigation shows its labels.
  static const double desktop = 1080;

  static ScreenSize forWidth(double width) {
    if (width >= desktop) return ScreenSize.desktop;
    if (width >= tablet) return ScreenSize.tablet;
    return ScreenSize.mobile;
  }
}
