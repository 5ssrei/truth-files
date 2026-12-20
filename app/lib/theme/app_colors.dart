import 'package:flutter/material.dart';

/// 色彩（docs/UI_DESIGN.md）
class AppColors {
  static const desk0 = Color(0xFF05070D);
  static const desk1 = Color(0xFF16254A);
  static const paper = Color(0xFFF1E6C8);
  static const paperShade = Color(0xFFE2D3AA);
  static const ink = Color(0xFF2B2118);
  /// 輸入欄文字（查證答案、警政資料庫條件）。
  static const fieldInk = Color(0xFF1D2433);
  static const inkMuted = Color(0xFF6B5B45);
  static const red = Color(0xFF8C2A1E);
  static const stamp = Color(0xFFB3261E);
  static const gold = Color(0xFFE9D08A);
  static const goldDeep = Color(0xFFCDAA5A);
  static const cork = Color(0xFFC47B3E);
  static const stickyYellow = Color(0xFFF4E27A);
  static const stickyPink = Color(0xFFF2C6C0);
  static const photoFrame = Color(0xFFFAF7F0);
  static const placeholder = Color(0xFFCFC6B0);
  static const tape = Color(0x99F5EFD8);

  static const deskGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [desk0, desk1],
  );
}
