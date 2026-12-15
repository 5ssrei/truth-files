import 'package:flutter/material.dart';

import '../../theme/breakpoints.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/desk_nav.dart';
import '../cases/cases_screen.dart';
import '../home/home_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../profile/profile_screen.dart';
import '../stats/traffic_stats_screen.dart';

/// 登入後主框架：手機底部導覽列，平板（≥ 840）左側導覽欄。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // 分頁第一次打開時才建立（例如交通統計不會在登入時就向後端查詢）
  final _visited = <int>{0};

  void _go(int i) => setState(() {
        _index = i;
        _visited.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenCases: () => _go(1), onOpenJournal: () => _go(4)),
      const CasesScreen(),
      const LeaderboardScreen(),
      const TrafficStatsScreen(),
      const ProfileScreen(),
    ];
    return LayoutBuilder(builder: (context, c) {
      final tablet = Breakpoints.isTablet(c.maxWidth);
      final body = DeskBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: _index, children: [
            for (var i = 0; i < pages.length; i++) _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
          ]),
        ),
      );
      if (tablet) {
        return Scaffold(
          body: Row(
            children: [
              DeskNavRail(selectedIndex: _index, onSelected: _go),
              Expanded(child: body),
            ],
          ),
        );
      }
      return Scaffold(
        body: body,
        bottomNavigationBar: DeskNavBar(selectedIndex: _index, onSelected: _go),
      );
    });
  }
}

/// 頁面內容寬度置中與上限，平板不會過寬。
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final tablet = Breakpoints.isTablet(c.maxWidth + 104);
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: tablet ? 32 : 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Breakpoints.contentMaxWidth),
            child: child,
          ),
        ),
      );
    });
  }
}
