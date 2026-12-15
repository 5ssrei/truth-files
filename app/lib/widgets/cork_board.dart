import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/case_models.dart';
import '../models/game_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'polaroid.dart';

/// 軟木塞線索牆：上排嫌疑犯拍立得、下方證據便利貼，玩家可用紅線把證據連到嫌疑犯。
/// 操作：先點便利貼（選取），再點拍立得 → 新增／移除紅線。
class CorkBoard extends StatelessWidget {
  const CorkBoard({
    super.key,
    required this.suspects,
    required this.evidence,
    required this.links,
    this.selectedEvidenceId,
    this.onEvidenceTap,
    this.onSuspectTap,
  });

  final List<Suspect> suspects;
  final List<EvidenceItem> evidence;
  final Set<BoardLink> links;
  final int? selectedEvidenceId;
  final ValueChanged<int>? onEvidenceTap;
  final ValueChanged<int>? onSuspectTap;

  static const _pad = 16.0;
  static const _gap = 10.0;
  static const _noteW = 112.0;
  static const _noteH = 78.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final n = math.max(suspects.length, 1);
      final pw = ((w - _pad * 2 - _gap * (n - 1)) / n).clamp(72.0, 140.0);
      final rowW = pw * n + _gap * (n - 1);
      final rowX = (w - rowW) / 2;
      const rowY = 22.0;
      final photoCenter = <int, Offset>{};
      final suspectRects = <int, Offset>{};
      for (var i = 0; i < suspects.length; i++) {
        final x = rowX + i * (pw + _gap);
        suspectRects[suspects[i].caseSuspectId] = Offset(x, rowY);
        photoCenter[suspects[i].caseSuspectId] = Offset(x + pw / 2, rowY + 8 + (pw - 16) / 2);
      }

      final notesTop = rowY + pw + 52;
      final cols = math.max(1, ((w - _pad * 2 + _gap) / (_noteW + _gap)).floor());
      final gridW = cols * _noteW + (cols - 1) * _gap;
      final gridX = (w - gridW) / 2;
      final noteRects = <int, Offset>{};
      for (var i = 0; i < evidence.length; i++) {
        final r = i ~/ cols, col = i % cols;
        noteRects[evidence[i].caseEvidenceId] =
            Offset(gridX + col * (_noteW + _gap), notesTop + r * (_noteH + _gap + 6));
      }
      final rows = (evidence.length / cols).ceil();
      final height = math.max(notesTop + rows * (_noteH + _gap + 6) + _pad, notesTop + _noteH);

      final lines = <(Offset, Offset)>[
        for (final l in links)
          if (noteRects[l.evidenceId] != null && photoCenter[l.suspectId] != null)
            (noteRects[l.evidenceId]! + const Offset(_noteW / 2, 6), photoCenter[l.suspectId]!),
      ];

      return SizedBox(
        width: w,
        height: height,
        child: Stack(
          children: [
            const Positioned.fill(child: _CorkTexture()),
            for (var i = 0; i < suspects.length; i++)
              Positioned(
                left: suspectRects[suspects[i].caseSuspectId]!.dx,
                top: rowY,
                child: Polaroid(
                  name: suspects[i].name,
                  imageAsset: suspects[i].assetPath,
                  width: pw,
                  rotation: (i.isEven ? -1 : 1) * 0.03,
                  onTap: onSuspectTap == null ? null : () => onSuspectTap!(suspects[i].caseSuspectId),
                ),
              ),
            for (var i = 0; i < evidence.length; i++)
              Positioned(
                left: noteRects[evidence[i].caseEvidenceId]!.dx,
                top: noteRects[evidence[i].caseEvidenceId]!.dy,
                child: _EvidenceNote(
                  item: evidence[i],
                  pink: i % 3 == 1,
                  rotation: ((i * 37) % 7 - 3) * 0.01,
                  selected: evidence[i].caseEvidenceId == selectedEvidenceId,
                  onTap: onEvidenceTap == null ? null : () => onEvidenceTap!(evidence[i].caseEvidenceId),
                ),
              ),
            // 紅線畫在最上層，看起來像釘在照片與便利貼上
            Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _StringPainter(lines)))),
          ],
        ),
      );
    });
  }
}

class _EvidenceNote extends StatelessWidget {
  const _EvidenceNote({required this.item, required this.pink, required this.rotation, required this.selected, this.onTap});

  final EvidenceItem item;
  final bool pink;
  final double rotation;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '證據便利貼 ${item.name}',
      child: GestureDetector(
        onTap: onTap,
        child: Transform.rotate(
          angle: rotation,
          child: Container(
            width: CorkBoard._noteW,
            height: CorkBoard._noteH,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
            decoration: BoxDecoration(
              color: pink ? AppColors.stickyPink : AppColors.stickyYellow,
              border: selected ? Border.all(color: AppColors.stamp, width: 3) : null,
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 5, offset: Offset(2, 3))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.categoryLabel,
                    style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 10))),
                const SizedBox(height: 2),
                Expanded(
                  child: Text(item.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.25))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StringPainter extends CustomPainter {
  _StringPainter(this.lines);

  final List<(Offset, Offset)> lines;

  @override
  void paint(Canvas canvas, Size size) {
    final string = Paint()
      ..color = AppColors.stamp
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final shadow = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    final pin = Paint()..color = AppColors.stamp;
    for (final (a, b) in lines) {
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 18); // 紅線微微下垂
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      canvas.drawPath(path.shift(const Offset(1.5, 2)), shadow);
      canvas.drawPath(path, string);
      canvas.drawCircle(a, 4, pin);
      canvas.drawCircle(b, 4, pin);
    }
  }

  @override
  bool shouldRepaint(covariant _StringPainter old) => old.lines.length != lines.length || old.lines != lines;
}

/// 軟木塞底色＋固定亂數雜點紋理。
class _CorkTexture extends StatelessWidget {
  const _CorkTexture();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.cork,
        border: Border.all(color: const Color(0xFF6B3E1E), width: 6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: CustomPaint(painter: _CorkPainter()),
    );
  }
}

class _CorkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final dark = Paint()..color = const Color(0x33402008);
    final light = Paint()..color = const Color(0x22FFE0B0);
    final count = (size.width * size.height / 260).clamp(0, 6000).toInt();
    for (var i = 0; i < count; i++) {
      final p = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      canvas.drawCircle(p, rnd.nextDouble() * 1.6 + 0.4, i.isEven ? dark : light);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
