/// 4-point spacing scale. Use these instead of magic numbers for all padding,
/// gaps and margins so rhythm stays consistent across the product.
abstract final class DsSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;
}

/// Corner-radius scale.
abstract final class DsRadii {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Elevation / shadow tokens expressed as reusable [BoxShadow] lists would
/// couple this to painting; instead we expose numeric elevations and let the
/// theme derive shadow colour from brightness.
abstract final class DsElevation {
  static const double none = 0;
  static const double low = 1;
  static const double medium = 3;
  static const double high = 8;
}
