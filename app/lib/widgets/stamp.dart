import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// 紅框旋轉印章；[animate] 為 true 時進場有「蓋章」縮放動畫。
class Stamp extends StatelessWidget {
  const Stamp({
    super.key,
    required this.text,
    this.color = AppColors.stamp,
    this.rotation = -0.18,
    this.fontSize = 18,
    this.animate = true,
  });

  final String text;
  final Color color;
  final double rotation;
  final double fontSize;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final stamp = Transform.rotate(
      angle: rotation,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(border: Border.all(color: color, width: 2.5), borderRadius: BorderRadius.circular(4)),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: fontSize * 0.6, vertical: fontSize * 0.2),
          decoration: BoxDecoration(border: Border.all(color: color, width: 1), borderRadius: BorderRadius.circular(2)),
          child: Text(
            text,
            style: AppFonts.typewriter(TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            )),
          ),
        ),
      ),
    );
    if (!animate) return stamp;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 2.2 - 1.2 * t, child: child),
      ),
      child: stamp,
    );
  }
}
