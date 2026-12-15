import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// 證據背包格子：空格顯示虛線框，取得後顯示證據名稱。
class EvidenceSlot extends StatelessWidget {
  const EvidenceSlot({super.key, this.label, this.icon = Icons.search, this.size = 88, this.onTap});

  final String? label;
  final IconData icon;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final filled = label != null;
    return Semantics(
      label: filled ? '證據：$label' : '空的證據欄',
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: CustomPaint(
          painter: filled ? null : _DashedBorderPainter(),
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(6),
            decoration: filled
                ? BoxDecoration(color: AppColors.paper, border: Border.all(color: AppColors.goldDeep, width: 1.5))
                : null,
            child: filled
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: AppColors.red, size: 26),
                      const SizedBox(height: 4),
                      Text(label!,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 11))),
                    ],
                  )
                : Icon(Icons.add, color: AppColors.gold.withValues(alpha: 0.5)),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const dash = 6.0, gap = 4.0;
    void line(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir = (b - a) / total;
      for (double d = 0; d < total; d += dash + gap) {
        canvas.drawLine(a + dir * d, a + dir * (d + dash).clamp(0, total), paint);
      }
    }

    line(Offset.zero, Offset(size.width, 0));
    line(Offset(size.width, 0), Offset(size.width, size.height));
    line(Offset(size.width, size.height), Offset(0, size.height));
    line(Offset(0, size.height), Offset.zero);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
