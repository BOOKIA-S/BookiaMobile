/// Spacing and corner radius tokens (logical pixels).
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Minimum touch target (COD-09).
  static const minTouchTarget = 48.0;
}

/// Small radii, like the web: they feel printed rather than "SaaS app".
abstract final class AppRadius {
  static const sm = 4.0;
  static const md = 6.0;
  static const lg = 8.0;
  static const pill = 999.0;
}
