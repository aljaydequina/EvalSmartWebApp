import 'package:flutter/material.dart';

class AppColors {
  // =========================================================
  // EXISTING SYSTEM COLORS
  // Kept unchanged so the other dashboards are not affected
  // while we test the new Admin UI.
  // =========================================================
  static const Color background = Color(0xFFF7F9FC);
  static const Color sidebarBg = Color(0xFF1B2559);
  static const Color sidebarText = Color(0xFFA0AEC0);
  static const Color textDark = Color(0xFF1B2559);
  static const Color textGray = Color(0xFF8A94A6);

  static const Color primaryStart = Color(0xFF4318FF);
  static const Color primaryEnd = Color(0xFF6A48FF);

  static const Color amber = Color(0xFFFFB547);
  static const Color coral = Color(0xFFE8735A);
  static const Color success = Color(0xFF05CD99);
  static const Color error = Color(0xFFEE5D50);

  // =========================================================
  // NEW ADMIN UI PALETTE
  // Admin-only for now so we can test the redesign safely.
  // =========================================================
  static const Color adminBackground = Color(0xFFF7F8FA);
  static const Color adminSurface = Color(0xFFFFFFFF);
  static const Color adminSurfaceMuted = Color(0xFFFAFAFB);

  static const Color adminPrimary = Color(0xFF7A0019);
  static const Color adminPrimaryDark = Color(0xFF520011);
  static const Color adminPrimarySoft = Color(0xFFF8E8EC);

  static const Color adminText = Color(0xFF1F2937);
  static const Color adminTextMuted = Color(0xFF667085);
  static const Color adminBorder = Color(0xFFE5E7EB);

  static const Color adminSuccess = Color(0xFF15803D);
  static const Color adminSuccessSoft = Color(0xFFECFDF3);
  static const Color adminWarning = Color(0xFFD97706);
  static const Color adminWarningSoft = Color(0xFFFFF7ED);
  static const Color adminDanger = Color(0xFFDC2626);
  static const Color adminDangerSoft = Color(0xFFFEF2F2);
}
