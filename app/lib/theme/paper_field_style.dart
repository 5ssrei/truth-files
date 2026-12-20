import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// 放在淺色底（[AppColors.photoFrame]）上的輸入欄與下拉選單樣式。
/// 全站主題是深色，沒有指定顏色時輸入文字會變成米色而看不清楚，所以這裡全部明確指定。
class PaperFieldStyle {
  static const fill = AppColors.photoFrame;

  /// 玩家輸入或選取的文字。
  static TextStyle get input => AppFonts.serif(const TextStyle(color: AppColors.fieldInk, fontSize: 15));

  /// 標籤、提示、單位：比輸入文字淡，對比仍在 4.5:1 以上。
  static TextStyle get label => AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 14));

  static InputDecoration decoration({String? label, String? hint, String? suffix}) {
    const line = OutlineInputBorder(borderSide: BorderSide(color: AppColors.inkMuted));
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      labelStyle: PaperFieldStyle.label,
      floatingLabelStyle: PaperFieldStyle.label,
      hintStyle: PaperFieldStyle.label,
      suffixStyle: PaperFieldStyle.label,
      isDense: true,
      filled: true,
      fillColor: fill,
      border: line,
      enabledBorder: line,
      focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppColors.red, width: 2)),
    );
  }
}
