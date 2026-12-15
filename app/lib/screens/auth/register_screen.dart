import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_controller.dart';
import '../../state/validators.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_text_field.dart';
import '../../widgets/sticky_note.dart';
import 'auth_layout.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _displayName = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_username, _email, _displayName, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthController>();
    final ok = await auth.register(
      username: _username.text,
      email: _email.text,
      password: _password.text,
      displayName: _displayName.text,
    );
    // 登入成功後回到最上層，AuthGate 會切換到首頁。
    if (ok && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return PopScope(
      onPopInvokedWithResult: (_, _) => auth.clearError(),
      child: AuthLayout(
        title: '新偵探登記',
        subtitle: '填寫資料，領取你的偵探證。',
        form: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PaperTextField(
                  fieldKey: const Key('reg-username'),
                  label: '帳號（英數字與底線）',
                  icon: Icons.badge_outlined,
                  controller: _username,
                  autofillHints: const [AutofillHints.newUsername],
                  textInputAction: TextInputAction.next,
                  validator: Validators.username,
                ),
                const SizedBox(height: 10),
                PaperTextField(
                  fieldKey: const Key('reg-email'),
                  label: 'Email',
                  icon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                const SizedBox(height: 10),
                PaperTextField(
                  fieldKey: const Key('reg-display'),
                  label: '偵探名稱（顯示於排行榜）',
                  icon: Icons.person_outline,
                  controller: _displayName,
                  textInputAction: TextInputAction.next,
                  validator: Validators.displayName,
                ),
                const SizedBox(height: 10),
                PaperTextField(
                  fieldKey: const Key('reg-password'),
                  label: '密碼（至少 8 碼）',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  validator: Validators.password,
                ),
                const SizedBox(height: 10),
                PaperTextField(
                  fieldKey: const Key('reg-confirm'),
                  label: '再次輸入密碼',
                  icon: Icons.lock_outline,
                  controller: _confirm,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) => v != _password.text ? '兩次輸入的密碼不一致' : null,
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 16),
                  StickyNote.pink(text: auth.error!, rotation: -0.01),
                ],
                const SizedBox(height: 24),
                RedButton(
                  key: const Key('register-submit'),
                  label: '註冊並登入',
                  icon: Icons.how_to_reg,
                  expand: true,
                  loading: auth.busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                FileOutlineButton(
                  label: '已有帳號，返回登入',
                  onPaper: true,
                  expand: true,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
