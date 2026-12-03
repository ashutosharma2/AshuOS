import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/destinations.dart';
import '../theme/app_breakpoints.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Puts the navigation where it suits the screen: along the bottom on a phone,
/// a narrow strip on a tablet, a full sidebar on a computer (ADR-003).
class AshuShell extends StatelessWidget {
  const AshuShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _open(int index) => navigationShell.goBranch(
    index,
    // Choosing the section you are already in takes you back to its start.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final size = AppBreakpoints.forWidth(MediaQuery.sizeOf(context).width);
    final current = navigationShell.currentIndex;

    if (size == ScreenSize.mobile) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: _BottomBar(current: current, onOpen: _open),
      );
    }
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SideNavigation(
            current: current,
            onOpen: _open,
            showLabels: size == ScreenSize.desktop,
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.current, required this.onOpen});

  final int current;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfacePrimary,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        // Five labels have to share one row, so they grow only a little. The
        // content above follows the device's text size in full.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.bottomBar),
            child: Row(
              children: [
                for (final item in Destination.values)
                  Expanded(
                    child: _NavItem(
                      item: item,
                      selected: item.index == current,
                      onTap: () => onOpen(item.index),
                      layout: _NavLayout.stacked,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.current,
    required this.onOpen,
    required this.showLabels,
  });

  final int current;
  final ValueChanged<int> onOpen;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('side-navigation'),
      width: showLabels ? AppSizes.sidebar : AppSizes.rail,
      decoration: const BoxDecoration(
        color: AppColors.surfacePrimary,
        border: BorderDirectional(end: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        right: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.small,
            vertical: AppSpacing.large,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.small,
                ),
                child: Semantics(
                  label: 'AshuOS',
                  child: ExcludeSemantics(
                    child: Text(
                      showLabels ? 'AshuOS' : 'A',
                      textAlign: showLabels ? null : TextAlign.center,
                      style: AppText.sectionTitle,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              for (final item in Destination.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.micro),
                  child: _NavItem(
                    item: item,
                    selected: item.index == current,
                    onTap: () => onOpen(item.index),
                    layout: showLabels
                        ? _NavLayout.labelled
                        : _NavLayout.iconOnly,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _NavLayout { stacked, labelled, iconOnly }

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.layout,
  });

  final Destination item;
  final bool selected;
  final VoidCallback onTap;
  final _NavLayout layout;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      selected ? item.selectedIcon : item.icon,
      size: 22,
      color: selected ? AppColors.accent : AppColors.textSecondary,
    );
    final textColor = selected
        ? AppColors.textPrimary
        : AppColors.textSecondary;

    final Widget content = switch (layout) {
      _NavLayout.stacked => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.compact),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: AppSpacing.micro),
            Text(
              item.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: AppText.metadata.copyWith(color: textColor),
            ),
          ],
        ),
      ),
      _NavLayout.labelled => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.small,
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                item.label,
                style: AppText.label.copyWith(color: textColor),
              ),
            ),
          ],
        ),
      ),
      _NavLayout.iconOnly => SizedBox(
        height: AppSizes.touchTarget,
        child: Center(child: icon),
      ),
    };

    final button = Semantics(
      key: ValueKey('nav-${item.name}'),
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        decoration: BoxDecoration(
          color: selected && layout != _NavLayout.stacked
              ? AppColors.accentBackground
              : Colors.transparent,
          borderRadius: AppRadii.button,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadii.button,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );

    return layout == _NavLayout.iconOnly
        ? Tooltip(
            message: item.label,
            excludeFromSemantics: true,
            child: button,
          )
        : button;
  }
}
