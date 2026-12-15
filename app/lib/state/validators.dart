/// 與後端 RegisterRequest 驗證規則一致。
class Validators {
  static final _username = RegExp(r'^[A-Za-z0-9_]+$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? v, String field) => (v == null || v.trim().isEmpty) ? '請輸入$field' : null;

  static String? username(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return '請輸入帳號';
    if (s.length < 3 || s.length > 50) return '帳號需 3～50 個字元';
    if (!_username.hasMatch(s)) return '帳號只能使用英數字與底線';
    return null;
  }

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return '請輸入 Email';
    if (s.length > 120 || !_email.hasMatch(s)) return 'Email 格式不正確';
    return null;
  }

  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return '請輸入密碼';
    if (s.length < 8 || s.length > 72) return '密碼需 8～72 個字元';
    return null;
  }

  static String? displayName(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return '請輸入偵探名稱';
    if (s.length > 50) return '偵探名稱最多 50 個字元';
    return null;
  }
}
