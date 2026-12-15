import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// 拍立得照片（白框＋圖釘＋名字）。沒有圖或圖載入失敗時顯示佔位人像。
///
/// 正式人物圖放在 app/assets/characters/（見 docs/ASSETS.md）。
class Polaroid extends StatelessWidget {
  const Polaroid({
    super.key,
    required this.name,
    this.imageAsset,
    this.caption,
    this.width = 150,
    this.rotation = 0,
    this.pinColor = AppColors.stamp,
    this.onTap,
  });

  final String name;
  final String? imageAsset;
  final String? caption;
  final double width;
  final double rotation;
  final Color pinColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final photoSize = width - 16;
    final photo = SizedBox(
      width: photoSize,
      height: photoSize,
      child: imageAsset == null
          ? const PlaceholderPortrait()
          : Image.asset(
              imageAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const PlaceholderPortrait(),
            ),
    );
    final frame = Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: const BoxDecoration(
        color: AppColors.photoFrame,
        boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          photo,
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 15)),
          ),
          if (caption != null)
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 11)),
            ),
        ],
      ),
    );
    final pinned = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        frame,
        Positioned(top: -7, child: _Pin(color: pinColor)),
      ],
    );
    final content = Transform.rotate(angle: rotation, child: pinned);
    if (onTap == null) return Semantics(label: name, child: content);
    return Semantics(
      button: true,
      label: name,
      child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: content),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(1, 2))],
        gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.6), color], radius: 0.6, center: const Alignment(-0.3, -0.3)),
      ),
    );
  }
}

/// 佔位人像：程式繪製的剪影，正式圖補上後自動替換。
class PlaceholderPortrait extends StatelessWidget {
  const PlaceholderPortrait({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.placeholder,
      child: CustomPaint(painter: _SilhouettePainter(), child: const SizedBox.expand()),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF8E846E);
    final w = size.width, h = size.height;
    canvas.drawCircle(Offset(w / 2, h * 0.38), w * 0.18, paint);
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.2, h * 0.62, w * 0.6, h * 0.45),
      topLeft: Radius.circular(w * 0.3),
      topRight: Radius.circular(w * 0.3),
    );
    canvas.drawRRect(body, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
