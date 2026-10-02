/// Line icons from the "vuesax/outline" set (Figma's "5000+ Icon Set —
/// Community"), exported to `assets/Icon/vuesax/outline/` and used in the
/// handful of places across the app where that set has a more accurate
/// glyph than Material Icons does for the same meaning.
///
/// Only the icons actually referenced somewhere in the app are listed
/// here — not the full exported set sitting in that folder — so nothing
/// in code ever points at an asset path by accident. Use with
/// [ImageIcon]: it applies the same `srcIn` color tint to these
/// single-color line PNGs that [Icon] applies to an [IconData], so it's a
/// drop-in replacement wherever a widget's icon slot is widened to accept
/// an arbitrary icon widget instead of a raw [IconData].
abstract final class VuesaxIcons {
  static const _base = 'assets/Icon/vuesax/outline';

  /// Bottom nav's History tab; "History" quick action on Community Home.
  static const clock = '$_base/clock.png';

  /// Bottom nav's Settings tab.
  static const setting2 = '$_base/setting-2.png';

  /// Settings' "Switch focus mode" row.
  static const arrowSwapHorizontal = '$_base/arrow-swap-horizontal.png';

  /// Mode Selection's Community option.
  static const people = '$_base/people.png';

  /// Onboarding's "Calls always get through" slide.
  static const callCalling = '$_base/call-calling.png';

  /// Session History's weekly chart pager (previous/next week).
  static const arrowLeft = '$_base/arrow-left.png';
  static const arrowRight = '$_base/arrow-right.png';
}
