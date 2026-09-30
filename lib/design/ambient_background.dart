import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_palette.dart';

/// The environment every screen sits on: the single sky photograph
/// `assets/images/main bg.png`, shown full-bleed in every theme and on
/// every screen (including the focus session) so the app reads as one
/// continuous place. There is no procedural glow or drift on top of it.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  static const _photo = 'assets/images/main bg.png';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;

    // `AppBarTheme.systemOverlayStyle` covers the status bar on screens
    // with an AppBar, but two screens deliberately have none (Active
    // Focus / Violation — see their doc comments), and neither controls
    // the Android system *navigation* bar at all. This region is the
    // single place that's guaranteed to wrap every screen, so it's the
    // right place to pin both consistently rather than duplicating this
    // per screen.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: palette.background,
            systemNavigationBarIconBrightness: isLight
                ? Brightness.dark
                : Brightness.light,
          ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: palette.background),
        child: Stack(
          fit: StackFit.expand,
          children: [Image.asset(_photo, fit: BoxFit.cover), child],
        ),
      ),
    );
  }
}
