// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Warna utama aplikasi
  static const Color primaryBlue = Color(0xFF2F80ED);
  static const Color secondaryBlue = Color(0xFF4F7FD3);
  static const Color lightBlue = Color(0xFFEAF3FF);
  static const Color softBlue = Color(0xFFF4F8FF);

  // Warna background
  static const Color background = Color(0xFFF7FAFF);
  static const Color card = Colors.white;

  // Warna teks
  static const Color textDark = Color(0xFF1E293B);
  static const Color textGrey = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  // Warna status
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  // Warna border dan divider
  static const Color border = Color(0xFFE2E8F0);
  static const Color inputFill = Color(0xFFF1F5F9);

  // Gradient seperti login/register
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6FA4E8), Color(0xFF4F7FD3)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Shadow standar card
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.08),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];
}
