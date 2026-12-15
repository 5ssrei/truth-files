/// 執行期設定。後端位址可用 --dart-define=API_BASE_URL=... 覆寫。
/// 注意：這裡只放「非機密」設定，AI（Gemini）Key 等機密絕不可出現在 APP。
class Env {
  /// 建置時給的值。部署版（Docker／nginx）用相對路徑「/api」，開發時預設直連本機後端。
  static const rawApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api',
  );

  /// 實際使用的後端位址。相對路徑（以 / 開頭）會接在目前網頁的來源後面，
  /// 例如平板開 http://192.168.1.20:8088 → http://192.168.1.20:8088/api，不用為每台裝置重新建置。
  static String get apiBaseUrl => resolve(rawApiBaseUrl, Uri.base);

  static String resolve(String raw, Uri page) {
    if (!raw.startsWith('/')) return raw;
    if (page.scheme != 'http' && page.scheme != 'https') return 'http://localhost:8080$raw';
    return '${page.origin}$raw';
  }
}
