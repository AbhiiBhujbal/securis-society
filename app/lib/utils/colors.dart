import 'package:flutter/material.dart';

class AppColors {
  // Primary — Deep Navy System
  static const Color primary = Color(0xFF1B2838);
  static const Color primaryDark = Color(0xFF0F1923);
  static const Color primaryLight = Color(0xFF2D4A5E);

  // Accent — Mint Emerald (CTA, highlights)
  static const Color accent = Color(0xFF00E5A0);
  static const Color accentDark = Color(0xFF00B87A);
  static const Color accentLight = Color(0xFFE0FFF4);

  // Secondary — Soft Purple (charts, secondary actions)
  static const Color secondary = Color(0xFF6C63FF);
  static const Color secondaryLight = Color(0xFFEDECFF);

  // Background & Surfaces
  static const Color background = Color(0xFFF8FAFB);
  static const Color surface = Colors.white;
  static const Color card = Colors.white;
  static const Color surfaceTinted = Color(0xFFF0F4F8);
  static const Color glassOverlay = Color(0x1FFFFFFF); // white 12%

  // Text
  static const Color textPrimary = Color(0xFF1A2233);
  static const Color textSecondary = Color(0xFF6B7A8D);
  static const Color textHint = Color(0xFFB0BEC5);

  // Status
  static const Color success = Color(0xFF00C48C);
  static const Color error = Color(0xFFFF4757);
  static const Color warning = Color(0xFFFFAA33);
  static const Color info = Color(0xFF4DA6FF);

  // Others
  static const Color divider = Color(0xFFE8EDF2);
  static const Color shadow = Color(0x14000000);
  static const Color overlay = Color(0x80000000);

  // Status chip colors
  static const Color pendingBg = Color(0xFFFFF3E0);
  static const Color pendingText = Color(0xFFE65100);
  static const Color approvedBg = Color(0xFFE0FFF4);
  static const Color approvedText = Color(0xFF00875A);
  static const Color rejectedBg = Color(0xFFFFE8EA);
  static const Color rejectedText = Color(0xFFC62828);
  static const Color overdueBg = Color(0xFFFFCDD2);
  static const Color overdueText = Color(0xFFB71C1C);
  static const Color paidBg = Color(0xFFE0FFF4);
  static const Color paidText = Color(0xFF00875A);

  // Status chip — additional
  static const Color activeBg = Color(0xFFE3F2FD);
  static const Color activeText = Color(0xFF1565C0);
  static const Color inProgressBg = Color(0xFFFFF8E1);
  static const Color inProgressText = Color(0xFFF57F17);
  static const Color manualBg = Color(0xFFFCE4EC);
  static const Color manualText = Color(0xFFAD1457);

  // Disabled / Inactive
  static const Color disabled = Color(0xFFCFD8DC);
  static const Color disabledText = Color(0xFF90A4AE);

  // Shimmer
  static const Color shimmerBase = Color(0xFFE8EDF2);
  static const Color shimmerHighlight = Color(0xFFF5F7FA);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accent, accentDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF1B2838), Color(0xFF2D4A5E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
