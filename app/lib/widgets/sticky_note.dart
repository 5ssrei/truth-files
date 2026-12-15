import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// 便利貼（黃／粉），可放文字或自訂內容。
class StickyNote extends StatelessWidget {
  const StickyNote({
    super.key,
    this.text,
    this.child,
    this.color = AppColors.stickyYellow,
    this.rotation = 0.02,
    this.width,
  }) : assert(text != null || child != null);

  const StickyNote.pink({super.key, this.text, this.child, this.rotation = -0.02, this.width})
      : color = AppColors.stickyPink;

  final String? text;
  final Widget? child;
  final Color color;
  final double rotation;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
        decoration: BoxDecoration(
          color: color,
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(2, 4))],
        ),
        child: child ??
            Text(text!, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 14, height: 1.4))),
      ),
    );
  }
}
