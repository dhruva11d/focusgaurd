import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_palette.dart';

/// The environment every screen sits on: currently just a plain fill in
/// [AppPalette.background], the same on every screen (including the focus
/// session) so the app reads as one continuous place. This used to be a
/// full-bleed photograph; that's been pulled out pending a replacement
/// background, so right now this is deliberately flat.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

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
        child: child,
      ),
    );
  }
}
