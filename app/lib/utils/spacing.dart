import 'package:flutter/material.dart';

/// Centralized spacing and sizing constants for consistent UI.
class AppSpacing {
  // Spacing scale
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  // Border radius
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusFull = 100;

  // Card properties
  static BorderRadius cardRadius = BorderRadius.circular(radiusLg);
  static BorderRadius chipRadius = BorderRadius.circular(radiusFull);
  static BorderRadius inputRadius = BorderRadius.circular(radiusMd);
  static BorderRadius buttonRadius = BorderRadius.circular(radiusMd);
  static BorderRadius sheetRadius = const BorderRadius.vertical(top: Radius.circular(radiusXl));

  // Paddings
  static const EdgeInsets screenPadding = EdgeInsets.all(base);
  static const EdgeInsets cardPadding = EdgeInsets.all(base);
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(horizontal: base, vertical: md);

  // Icon sizes
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconBase = 24;
  static const double iconLg = 32;
  static const double iconXl = 48;
  static const double iconXxl = 64;

  // Elevation / shadow
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}
