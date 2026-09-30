/// Centralized spacing scale — the whitespace vocabulary a cardless,
/// typography-led layout depends on to read as intentional rather than
/// merely empty.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;
}

/// Restrained corner radii — used sparingly (glass surfaces, controls),
/// never applied reflexively to every container.
abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;

  /// The one primary "hero card" per screen (the focus timer, the
  /// shared session surface) gets a visibly larger radius than every
  /// other glass surface — it's the one object meant to read as a
  /// distinct, singular thing.
  static const double xl = 32;
  static const double pill = 999;
}
