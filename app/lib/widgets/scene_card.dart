import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'buttons.dart';
import 'stamp.dart';

/// 調查地點卡片：16:9 場景圖（缺圖時為佔位插畫）＋地點名稱＋搜查按鈕。
class SceneCard extends StatelessWidget {
  const SceneCard({
    super.key,
    required this.location,
    required this.collected,
    required this.total,
    this.sceneAsset,
    this.onSearch,
    this.busy = false,
  });

  final String location;
  final int collected;
  final int total;
  final String? sceneAsset;
  final VoidCallback? onSearch;
  final bool busy;

  bool get searched => collected >= total;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.desk1,
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 5))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                sceneAsset == null
                    ? const PlaceholderScene()
                    : Image.asset(sceneAsset!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const PlaceholderScene()),
                if (searched)
                  const Positioned(right: 12, top: 12, child: Stamp(text: '已搜查', fontSize: 13, animate: false)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location,
                          style: AppFonts.serif(const TextStyle(
                              color: AppColors.paper, fontSize: 16, fontWeight: FontWeight.w700))),
                      Text('證據 $collected / $total',
                          style: AppFonts.typewriter(TextStyle(color: AppColors.gold.withValues(alpha: 0.8), fontSize: 12))),
                    ],
                  ),
                ),
                searched
                    ? const Icon(Icons.check_circle, color: AppColors.gold)
                    : RedButton(label: '搜查', icon: Icons.search, loading: busy, onPressed: onSearch),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 場景佔位圖：雨夜街景剪影。
class PlaceholderScene extends StatelessWidget {
  const PlaceholderScene({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ScenePainter(), child: const SizedBox.expand());
  }
}

class _ScenePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B2A4A), Color(0xFF3A4660)],
        ).createShader(Offset.zero & size),
    );
    final bld = Paint()..color = const Color(0xFF111827);
    final widths = [0.14, 0.1, 0.18, 0.12, 0.16, 0.11, 0.19];
    final heights = [0.55, 0.4, 0.65, 0.35, 0.5, 0.6, 0.45];
    var x = 0.0;
    for (var i = 0; x < w; i++) {
      final bw = widths[i % widths.length] * w;
      final bh = heights[i % heights.length] * h;
      canvas.drawRect(Rect.fromLTWH(x, h - bh, bw - 2, bh), bld);
      x += bw;
    }
    final rain = Paint()
      ..color = const Color(0x55C9D6EA)
      ..strokeWidth = 1;
    for (var i = 0; i < 70; i++) {
      final rx = (i * 53 % 100) / 100 * w;
      final ry = (i * 29 % 100) / 100 * h;
      canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 12), rain);
    }
    final tp = TextPainter(
      text: const TextSpan(text: '場景圖待補', style: TextStyle(color: Color(0x99F1E6C8), fontSize: 12)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(10, h - tp.height - 8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
