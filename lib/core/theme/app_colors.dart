import 'package:flutter/material.dart';

/// Palet warna brand & warna semantik status.
class AppColors {
  AppColors._();

  /// Seed color korporat (biru #2C5EAD) untuk ColorScheme.fromSeed —
  /// seluruh skema warna UI diturunkan dari sini.
  static const Color seed = Color(0xFF2C5EAD);

  /// Aksen biru muda SRN (dari logo) bila dibutuhkan.
  static const Color brandBlue = Color(0xFF2BA9E0);

  /// Aksen oranye SRN (dari logo) bila dibutuhkan sebagai warna sekunder.
  static const Color brandOrange = Color(0xFFFE7F2D);

  // Warna status (badge/snackbar).
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFED6C02);
  static const Color danger = Color(0xFFC62828);
  static const Color info = Color(0xFF0277BD);

  // Netral umum.
  static const Color scaffoldLight = Color(0xFFF6F8FA);
}
