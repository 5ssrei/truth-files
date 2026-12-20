import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'api/endpoints.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/home_shell.dart';
import 'state/auth_controller.dart';
import 'state/guide_prefs.dart';
import 'state/token_storage.dart';
import 'theme/app_theme.dart';
import 'widgets/desk_background.dart';

class TruthFilesApp extends StatelessWidget {
  const TruthFilesApp({super.key, required this.api, required this.storage, this.prefs});

  final ApiClient api;
  final TokenStorage storage;

  /// 遊戲說明是否看過（預設存在這台裝置；測試可傳入記憶體版本）。
  final GuidePrefs? prefs;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<CaseApi>(create: (_) => CaseApi(api)),
        Provider<GameApi>(create: (_) => GameApi(api)),
        Provider<PoliceDbApi>(create: (_) => PoliceDbApi(api)),
        Provider<GuidePrefs>.value(value: prefs ?? DeviceGuidePrefs()),
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController(api: api, storage: storage)..restore(),
        ),
      ],
      child: MaterialApp(
        title: '真相檔案：AI 推理偵探',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('zh', 'TW'),
        supportedLocales: const [Locale('zh', 'TW'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}

/// 依登入狀態切換：啟動中 → 讀取畫面；未登入 → 登入頁；已登入 → 主畫面。
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthController, AuthStatus>((a) => a.status);
    return switch (status) {
      AuthStatus.unknown => const Scaffold(
          body: DeskBackground(child: Center(child: CircularProgressIndicator())),
        ),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => const HomeShell(),
    };
  }
}
