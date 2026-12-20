import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

class DeskDestination {
  const DeskDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// 導覽項目：首頁／案件／排行榜／交通檔案／我的。
const deskDestinations = [
  DeskDestination('首頁', Icons.home_outlined),
  DeskDestination('案件', Icons.folder_open_outlined),
  DeskDestination('排行榜', Icons.emoji_events_outlined),
  DeskDestination('交通檔案', Icons.bar_chart_outlined),
  DeskDestination('我的', Icons.person_outline),
];

/// 手機：底部導覽列（深藍黑，選中為金色）。
class DeskNavBar extends StatelessWidget {
  const DeskNavBar({super.key, required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.desk0,
        border: Border(top: BorderSide(color: Color(0x33E9D08A))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < deskDestinations.length; i++)
                Expanded(
                  child: _NavItem(
                    destination: deskDestinations[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 平板：左側導覽欄。
class DeskNavRail extends StatelessWidget {
  const DeskNavRail({super.key, required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      decoration: const BoxDecoration(
        color: AppColors.desk0,
        border: Border(right: BorderSide(color: Color(0x33E9D08A))),
      ),
      child: SafeArea(
        right: false,
        // 手機橫放時寬度也會用左側導覽欄，但高度不足以放下全部項目，所以要能捲動
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),
              Text('TRUTH\nFILES',
                  textAlign: TextAlign.center,
                  style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 15, height: 1.1))),
              const SizedBox(height: 24),
              for (var i = 0; i < deskDestinations.length; i++)
                SizedBox(
                  height: 76,
                  child: _NavItem(
                    destination: deskDestinations[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.selected, required this.onTap});

  final DeskDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.gold : AppColors.paper.withValues(alpha: 0.6);
    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? AppColors.gold.withValues(alpha: 0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(destination.icon, color: color),
            ),
            const SizedBox(height: 4),
            Text(destination.label, style: AppFonts.serif(TextStyle(color: color, fontSize: 12))),
          ],
        ),
      ),
    );
  }
}
