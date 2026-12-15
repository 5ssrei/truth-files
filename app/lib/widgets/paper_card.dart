import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 米色紙張卡片，可選膠帶與些微旋轉。
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.tape = false,
    this.rotation = 0,
    this.color = AppColors.paper,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool tape;

  /// 弧度，建議 -0.03 ~ 0.03。
  final double rotation;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: AppColors.paperShade),
        boxShadow: const [
          BoxShadow(color: Color(0x80000000), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppColors.ink),
        child: child,
      ),
    );
    final withTape = !tape
        ? card
        : Stack(
            clipBehavior: Clip.none,
            children: [
              card,
              Positioned(
                top: -10,
                left: 0,
                right: 0,
                child: Center(
                  child: Transform.rotate(
                    angle: -0.04,
                    child: Container(width: 96, height: 22, color: AppColors.tape),
                  ),
                ),
              ),
            ],
          );
    return rotation == 0 ? withTape : Transform.rotate(angle: rotation, child: withTape);
  }
}
