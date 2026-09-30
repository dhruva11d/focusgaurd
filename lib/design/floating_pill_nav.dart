import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'glass_surface.dart';

/// A floating capsule bottom nav — the navigation model the reference set
/// (the wallet app, the notes app) uses consistently: a pill island
/// hovering above content with generous side margin, not an edge-to-edge
/// Material `BottomNavigationBar`. One [GlassSurface] holding every item,
/// so the whole bar reads as a single piece of glass rather than a row of
/// separate buttons.
class FloatingPillNav extends StatelessWidget {
  const FloatingPillNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<FloatingPillNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: GlassSurface(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.pill)),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++)
              _NavItem(
                item: items[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
          ],
        ),
      ),
    );
  }
}

class FloatingPillNavItem {
  const FloatingPillNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingPillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.accent : palette.onSurfaceFaint;

    // Unselected tabs show only an icon, so the label has to come from
    // semantics; `excludeSemantics` stops the visible label (selected tab
    // only) from being announced a second time.
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppMotion.medium,
          curve: AppMotion.mediumCurve,
          padding: EdgeInsets.symmetric(
            horizontal: selected ? AppSpacing.md : AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? palette.accent.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.pill),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: 22, color: color),
              AnimatedSize(
                duration: AppMotion.medium,
                curve: AppMotion.mediumCurve,
                child: selected
                    ? Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Text(
                          item.label,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: color, letterSpacing: 0.2),
                        ),
                      )
                    : const SizedBox(height: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
