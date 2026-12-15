import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/stamp.dart';
import '../shell/home_shell.dart';

/// 我的：偵探證與遊戲紀錄（偵探日誌）。
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _statusText = {'IN_PROGRESS': '調查中', 'SOLVED': '已破案', 'FAILED': '未破案'};

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final p = auth.profile;
    if (p == null) return const SizedBox.shrink();
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('偵探日誌', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 22))),
          const SizedBox(height: 16),
          PaperCard(
            tape: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DETECTIVE ID', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, letterSpacing: 2))),
                      const SizedBox(height: 6),
                      Text(p.displayName, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
                      Text('@${p.username} · ${p.email}', style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
                    ],
                  ),
                ),
                Stamp(text: p.role == 'ADMIN' ? '管理員' : '認證', fontSize: 14, animate: false),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('遊戲紀錄', style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700))),
                const SizedBox(height: 8),
                if (p.records.isEmpty)
                  Text('尚未開始任何案件。', style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted)))
                else
                  for (final r in p.records)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.caseTitle, style: AppFonts.serif(const TextStyle(color: AppColors.ink))),
                      subtitle: Text('指認 ${r.attempts} 次 · 提示 ${r.hintsUsed} 次',
                          style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
                      trailing: Text('${_statusText[r.status] ?? r.status}  ${r.score} 分',
                          style: AppFonts.serif(TextStyle(
                              color: r.status == 'SOLVED' ? AppColors.red : AppColors.inkMuted, fontWeight: FontWeight.w700))),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: FileOutlineButton(
              key: const Key('logout'),
              label: '登出',
              icon: Icons.logout,
              onPressed: () => context.read<AuthController>().logout(),
            ),
          ),
        ],
      ),
    );
  }
}
