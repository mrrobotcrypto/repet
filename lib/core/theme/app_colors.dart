import 'package:flutter/material.dart';

class AppColors {
  // ── Base Colors (Dark/Dev Aesthetic) ──
  static const Color background = Color(0xFF0D0D0D); // Deep Black
  static const Color surface = Color(0xFF1A1A1A);    // Dark Grey Surface
  static const Color primary = Color(0xFF00FF41);    // Matrix Green
  static const Color accent = Color(0xFF00E5FF);     // Cyber Blue

  // ── Text Colors ──
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFAAAAAA);
  static const Color textMuted = Color(0xFF666666);

  // ── Pet Health Status Colors ──
  /// Healthy (80-100% Health)
  static const Color healthHigh = Color(0xFF00FF41);   // Vibrant Green
  
  /// Hungry (40-79% Health)
  static const Color healthMedium = Color(0xFFFFD600); // Warning Yellow
  
  /// Starving (1-39% Health)
  static const Color healthLow = Color(0xFFFF3D00);    // Danger Red
  
  /// Dead (0% Health)
  static const Color healthDead = Color(0xFF757575);   // Ghostly Grey

  // ── Utility Colors ──
  static const Color error = Color(0xFFCF6679);
  static const Color success = Color(0xFF00FF41);
  static const Color info = Color(0xFF2196F3);

  /// Returns the appropriate color based on pet health percentage (0.0 to 1.0).
  static Color getHealthColor(double percentage) {
    if (percentage <= 0) return healthDead;
    if (percentage < 0.4) return healthLow;
    if (percentage < 0.8) return healthMedium;
    return healthHigh;
  }
}
