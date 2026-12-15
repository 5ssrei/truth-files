/// 執行期設定。後端位址可用 --dart-define=API_BASE_URL=... 覆寫。
/// 注意：這裡只放「非機密」設定，AI（Gemini）Key 等機密絕不可出現在 APP。
class Env {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api',
  );
}
