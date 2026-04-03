import 'dart:ui';
import 'package:flutter/material.dart';

/// App color palette — Blue → Purple → Cyan gradient theme
class AppColors {
  AppColors._();

  // Primary gradient colors
  static const Color primary = Color(0xFF4A90D9);       // Blue
  static const Color secondary = Color(0xFF7B5EA7);     // Purple
  static const Color accent = Color(0xFF00BCD4);        // Cyan

  // Gradient definitions
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF0D1B2A), Color(0xFF1A1A3E), Color(0xFF0D2E3F)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient lightSplashGradient = LinearGradient(
    colors: [Color(0xFFF5F7FA), Color(0xFFE6EFFD), Color(0xFFFFFFFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // Surface colors
  static const Color darkBackground = Color(0xFF0D1117);
  static const Color darkSurface = Color(0xFF161B22);
  static const Color darkCard = Color(0xFF1C2333);

  static const Color lightBackground = Color(0xFFF5F7FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);

  // Text
  static const Color textPrimaryDark = Color(0xFFE6EDF3);
  static const Color textSecondaryDark = Color(0xFF8B949E);
  static const Color textPrimaryLight = Color(0xFF1C2333);
  static const Color textSecondaryLight = Color(0xFF6E7681);

  // Status
  static const Color success = Color(0xFF3FB950);
  static const Color error = Color(0xFFF85149);
  static const Color warning = Color(0xFFD29922);

  // Map overlay
  static const Color mapOverlayDark = Color(0xCC0D1117);

  // OTP input
  static const Color otpFilled = Color(0xFF4A90D9);
  static const Color otpBorder = Color(0xFF30363D);
  static const Color otpBorderLight = Color(0xFFE0E0E0);
}
