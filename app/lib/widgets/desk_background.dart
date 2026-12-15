import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 全域深藍黑桌面背景。
class DeskBackground extends StatelessWidget {
  const DeskBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.deskGradient),
      child: child,
    );
  }
}
