import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'glass_surface.dart';

/// A floating capsule bottom nav — the navigation model the reference set
/// (the wallet app, the notes app) uses consistently: a pill island
/// hovering above content with generous side margin, not an edge-to-edge
/// Material `BottomNavigationBar`. One [GlassSurface] holds the whole bar
/// (icons and the selected indicator both), so everything stays clipped to
/// — and reads as one piece of — that single capsule of glass.
///
/// Selection is shown by elevation, not color — a frosted glass lens
/// slides to sit over whichever icon is active, the same physical language
/// as a segmented toggle (think: the iOS weather app's condition
/// switcher) rather than a tinted pill growing a label. The lens stays
/// fully **inside** the bar — smaller than the bar is tall, with an even
/// margin of visible bar above and below it — rather than floating above
/// or past its edges; its own `BackdropFilter` just re-diffuses whatever
/// the bar is already showing beneath it, so the lens reads as *more
/// glass*, not as a separately colored shape painted on top. Icons alone
/// carry meaning; nothing here is text, so there's no label to
/// mistranslate or truncate — [Semantics] below still names each tab for
/// screen readers.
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

  static const _barInnerHeight = 76.0;
  static const _barPadding = AppSpacing.xs;

  /// Smaller than the bar's own inner height, so an even margin of plain
  /// bar glass remains visible above and below it — and the lens's own
  /// bottom contact-shadow (see `_Puck`) has room to actually show within
  /// that margin instead of being clipped by the bar's own edge.
  static const _puckSize = 68.0;

  static const _barRadius = BorderRadius.all(Radius.circular(AppRadii.pill));

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: Stack(
        children: [
          GlassSurface(
            borderRadius: _barRadius,
            padding: const EdgeInsets.all(_barPadding),
            child: _buildContent(context),
          ),
          // A faint shadow cast *inward* along the bar's own rim
          // (`BlurStyle.inner`) rather than outward — it reads as the
          // glass being a shallow, hollowed-out container rather than a
          // flat slab, same idea as the lens's own contact shadow but
          // turned inside-out to shade the bar's edge instead.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: _barRadius,
                boxShadow: [
                  BoxShadow(
                    color: palette.glassShadow.withValues(alpha: 0.16),
                    blurRadius: 10,
                    spreadRadius: -1,
                    blurStyle: BlurStyle.inner,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / items.length;
        final puckLeft =
            slotWidth * selectedIndex + (slotWidth - _puckSize) / 2;

        return SizedBox(
          width: constraints.maxWidth,
          height: _barInnerHeight,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: AppMotion.medium,
                curve: AppMotion.mediumCurve,
                left: puckLeft,
                top: (_barInnerHeight - _puckSize) / 2,
                width: _puckSize,
                height: _puckSize,
                child: const _Puck(size: _puckSize),
              ),
              // Icons painted last so they're always crisp and on top
              // — never blurred or dimmed by the puck's glass beneath
              // them.
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavItem(
                        item: items[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class FloatingPillNavItem {
  const FloatingPillNavItem({required this.icon, required this.label});

  /// A builder rather than a raw [IconData] so a tab can use either a
  /// Material glyph or a [VuesaxIcons] asset (via [ImageIcon]) — both
  /// render through the exact same size/color contract `_NavItem` already
  /// animates, so neither looks or behaves different from the other.
  final Widget Function(double size, Color color) icon;
  final String label;
}

/// Tiny sparkle specks scattered around the puck's main glint — alignment
/// within the lens, diameter as a fraction of puck `size`, and opacity.
/// Clustered near the glint's corner rather than spread evenly, the way
/// real light scatter concentrates around its source instead of coating
/// the whole surface evenly.
const _puckSparkles = [
  (alignment: Alignment(-0.08, -0.72), size: 0.045, alpha: 0.55),
  (alignment: Alignment(0.18, -0.38), size: 0.035, alpha: 0.45),
  (alignment: Alignment(-0.58, -0.12), size: 0.03, alpha: 0.4),
  (alignment: Alignment(0.42, 0.05), size: 0.025, alpha: 0.35),
];

/// The glass lens over the selected tab — styled as a bead of water
/// resting on the bar rather than a flat disc painted onto it. The
/// rim/highlight is rendered, not a static artwork: a refractive bezel
/// gradient (light catching the top-left edge, fading to a faint shadow
/// at the bottom-right), a broad specular crescent near the top, a tight
/// off-center glint (the actual refraction point a droplet throws off),
/// a few scattered sparkle specks around it, and an inner rim darkening
/// along the base where a droplet's curved edge pools shadow against the
/// surface. Elevation comes from two layers — a soft halo on every side
/// (so it visibly sits *above* the bar, not flush with it) plus a
/// deeper, directional contact shadow ([_PuckContactShadowPainter])
/// traced around its lower curvature, the way light wraps a raised
/// sphere's underside rather than marking a flat spot beneath it.
/// Beneath the bezel, almost no color is added — what reads as the
/// lens's "fill" is the bar's own glass showing through, pushed through
/// a second, stronger [BackdropFilter] blur so that region reads as
/// denser/more diffused glass rather than a flat painted circle. Sized
/// smaller than the bar it sits in (see [FloatingPillNav._puckSize] vs
/// `_barInnerHeight`), so it stays contained rather than spilling past
/// the bar's own edges.
class _Puck extends StatelessWidget {
  const _Puck({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        // The contact shadow below is deliberately positioned past this
        // box's own bottom edge (see its comment) — it must not be
        // clipped to size x size, only to the bar above it.
        clipBehavior: Clip.none,
        children: [
          // A soft halo all around the lens, not just underneath — the
          // rest it visibly sits ABOVE the bar on every side, like a
          // bead of water resting on a surface rather than a flat disc
          // painted onto it.
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: palette.glassShadow.withValues(alpha: 0.10),
                  blurRadius: size * 0.22,
                  spreadRadius: size * 0.005,
                  offset: Offset(0, size * 0.045),
                ),
                // A second, un-offset pass so the top edge reads as
                // sitting above the bar too, not just the bottom —
                // fainter than the directional shadow above, the way a
                // droplet still casts a thin shadow line on the side
                // facing the light, just far weaker than its underside.
                BoxShadow(
                  color: palette.glassShadow.withValues(alpha: 0.04),
                  blurRadius: size * 0.08,
                  spreadRadius: size * -0.01,
                ),
              ],
            ),
          ),
          // The elevation cue, done as an actual *contact* shadow — a
          // light, heavily blurred arc that follows the circle's own
          // lower curvature (left side, bottom, and right side, not just
          // a flat line centered under it), the way light wrapping a
          // raised sphere shades its whole underside rather than just the
          // point directly beneath it. Deepened further than the halo
          // above for a more pronounced "popped" bulge.
          CustomPaint(
            size: Size.square(size * 1.3),
            painter: _PuckContactShadowPainter(
              color: palette.glassShadow.withValues(alpha: 0.09),
            ),
          ),
          ClipOval(
            child: BackdropFilter(
              // Stronger than the bar's own blur — re-diffuses what the
              // bar is already showing through this spot, rather than
              // painting a new color over it. This is what makes the lens
              // read as "more glass," not a different material.
              filter: ImageFilter.blur(
                sigmaX: palette.glassBlurSigma * 1.4,
                sigmaY: palette.glassBlurSigma * 1.4,
              ),
              // A hair of extra highlight wash — "slightly more
              // dimensional than the bar behind it," never an opaque fill
              // of its own.
              child: ColoredBox(
                color: palette.glassHighlight.withValues(alpha: 0.12),
                child: SizedBox(width: size, height: size),
              ),
            ),
          ),
          // The refractive bezel and specular crescent both need to stay
          // inside the circular lens boundary, not just their own
          // rectangular bounds.
          ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // Refractive bezel: the curved edge of a molded glass
                  // lens — bright where it catches light top-left,
                  // fading through a transparent body to a faint shadow
                  // bottom-right.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.85),
                          Colors.white.withValues(alpha: 0.20),
                          Colors.white.withValues(alpha: 0),
                          Colors.black.withValues(alpha: 0.10),
                        ],
                        stops: const [0, 0.25, 0.65, 1],
                      ),
                      border: Border.all(
                        width: 1.5,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  // Specular highlight crescent — overhead studio light
                  // reflecting off the lens's own convex top edge.
                  Padding(
                    padding: EdgeInsets.only(top: size * 0.03),
                    child: Container(
                      width: size * 0.65,
                      height: size * 0.22,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.elliptical(size * 0.32, size * 0.12),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.75),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // A tight, bright glint — the actual refraction point a
                  // bead of water throws off, distinct from the broader
                  // crescent above and offset toward one side the way a
                  // real droplet's glint never sits dead-center.
                  Align(
                    alignment: const Alignment(-0.42, -0.52),
                    child: Container(
                      width: size * 0.16,
                      height: size * 0.16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.75),
                            Colors.white.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // A few tiny sparkle specks scattered near the main
                  // glint — the micro-flecks of light a real water
                  // surface scatters around its primary highlight, kept
                  // small and faint enough to read as texture rather than
                  // competing with the main glint above.
                  for (final speck in _puckSparkles)
                    Align(
                      alignment: speck.alignment,
                      child: Container(
                        width: size * speck.size,
                        height: size * speck.size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: speck.alpha),
                        ),
                      ),
                    ),
                  // Inner rim darkening along the base — where a droplet's
                  // curved edge thickens and pools shadow against the
                  // surface it rests on, read from inside the lens rather
                  // than outside it.
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: size,
                      height: size * 0.3,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(size / 2),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0),
                            Colors.black.withValues(alpha: 0.05),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the lens's contact shadow as a thick, heavily blurred arc traced
/// around the circle's lower ~160° (through the left side, the bottom, and
/// the right side) rather than a flat shape centered under it — so the
/// shadow reads as wrapping the object's underside, not as a separate mark
/// floating beneath it.
class _PuckContactShadowPainter extends CustomPainter {
  const _PuckContactShadowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final canvasRadius = size.width / 2;
    final arcRadius = canvasRadius * 0.78;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = canvasRadius * 0.34
      ..strokeCap = StrokeCap.round
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, canvasRadius * 0.26);

    // Flutter's arc angle is 0 = due east, increasing clockwise. Starting
    // just above due-east and sweeping down through south (bottom) to just
    // above due-west covers the left side, the bottom, and the right side
    // — not the top.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: arcRadius),
      math.pi * 0.08,
      math.pi * 0.84,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _PuckContactShadowPainter oldDelegate) =>
      color != oldDelegate.color;
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingPillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  // Press feedback only — bounded while a finger is down, same convention
  // as `PrimaryActionButton`, never a repeating animation.
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = widget.selected ? palette.onSurface : palette.onSurfaceFaint;

    // Unselected tabs show only an icon, so the label has to come from
    // semantics; `excludeSemantics` stops a visible label (there is none
    // now) from being announced a second time.
    return Semantics(
      key: ValueKey('navTab_${widget.item.label}'),
      button: true,
      selected: widget.selected,
      label: widget.item.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          // Press feedback — fast, bounded while a finger is down.
          scale: _pressed ? 0.90 : 1,
          duration: AppMotion.fast,
          curve: AppMotion.fastCurve,
          child: AnimatedScale(
            // The selected tab's icon reads noticeably larger than its
            // neighbors, growing in on the same timing as the lens
            // sliding in to meet it.
            scale: widget.selected ? 1.2 : 1,
            duration: AppMotion.medium,
            curve: AppMotion.mediumCurve,
            child: Center(
              // Crisp and sharp at all times — never inside the puck's
              // blur, see this file's layering comment above.
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(begin: color, end: color),
                duration: AppMotion.medium,
                curve: AppMotion.mediumCurve,
                builder: (context, animatedColor, _) =>
                    widget.item.icon(26, animatedColor ?? color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
