import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 字體：Special Elite（打字機，僅拉丁字元）＋ Noto Serif TC（中文）。
/// 測試時設 [useGoogleFonts] = false，避免下載字型。
class AppFonts {
  static bool useGoogleFonts = true;

  static TextStyle serif([TextStyle? style]) =>
      useGoogleFonts ? GoogleFonts.notoSerifTc(textStyle: style) : (style ?? const TextStyle());

  /// 打字機字體；中文字自動改用 Noto Serif TC。
  static TextStyle typewriter([TextStyle? style]) {
    if (!useGoogleFonts) return style ?? const TextStyle();
    final serifFamily = GoogleFonts.notoSerifTc().fontFamily;
    return GoogleFonts.specialElite(textStyle: style)
        .copyWith(fontFamilyFallback: [?serifFamily]);
  }

  static TextTheme textTheme(TextTheme base) =>
      useGoogleFonts ? GoogleFonts.notoSerifTcTextTheme(base) : base;
}
