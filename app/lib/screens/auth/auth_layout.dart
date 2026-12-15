import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/polaroid.dart';
import '../../widgets/stamp.dart';
import '../../widgets/sticky_note.dart';

/// 登入／註冊共用版面：手機單欄；平板左側為案件桌面裝飾、右側為表單。
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.subtitle, required this.form});

  final String title;
  final String subtitle;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DeskBackground(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, c) {
            final tablet = Breakpoints.isTablet(c.maxWidth);
            final card = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: PaperCard(
                tape: true,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('TRUTH FILES',
                                  style: AppFonts.typewriter(const TextStyle(
                                      color: AppColors.red, fontSize: 14, letterSpacing: 4))),
                              const SizedBox(height: 4),
                              Text(title,
                                  style: AppFonts.serif(const TextStyle(
                                      color: AppColors.ink, fontSize: 26, fontWeight: FontWeight.w700))),
                              const SizedBox(height: 4),
                              Text(subtitle,
                                  style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 14))),
                            ],
                          ),
                        ),
                        const Stamp(text: '機密', fontSize: 16),
                      ],
                    ),
                    const SizedBox(height: 20),
                    form,
                  ],
                ),
              ),
            );
            final scroll = SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: tablet ? 48 : 20, vertical: 32),
              child: Center(child: card),
            );
            if (!tablet) return scroll;
            return Row(
              children: [
                const Expanded(child: _DeskShowcase()),
                Expanded(child: scroll),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// 平板左側：拍立得與便利貼裝飾。
class _DeskShowcase extends StatelessWidget {
  const _DeskShowcase();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 380,
        height: 420,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(left: 10, top: 20, child: Polaroid(name: '???', caption: '嫌疑犯 A', rotation: -0.08)),
            const Positioned(right: 10, top: 60, child: Polaroid(name: '???', caption: '嫌疑犯 B', rotation: 0.06)),
            const Positioned(
              left: 60,
              bottom: 10,
              child: StickyNote(text: '真相只有一個。\n證據會說話。', width: 170, rotation: -0.04),
            ),
            Positioned(
              right: 30,
              bottom: 40,
              child: Text('CASE\nCLOSED?',
                  style: AppFonts.typewriter(TextStyle(
                      color: AppColors.gold.withValues(alpha: 0.7), fontSize: 22, height: 1.1))),
            ),
          ],
        ),
      ),
    );
  }
}
