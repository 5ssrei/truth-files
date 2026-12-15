import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_controller.dart';
import '../../state/validators.dart';
import '../../theme/app_colors.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_text_field.dart';
import '../../widgets/sticky_note.dart';
import 'auth_layout.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AuthController>().login(_username.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return AuthLayout(
      title: '偵探登入',
      subtitle: '出示證件，進入案件檔案室。',
      form: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PaperTextField(
                fieldKey: const Key('login-username'),
                label: '帳號或 Email',
                icon: Icons.badge_outlined,
                controller: _username,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                validator: (v) => Validators.required(v, '帳號或 Email'),
              ),
              const SizedBox(height: 12),
              PaperTextField(
                fieldKey: const Key('login-password'),
                label: '密碼',
                icon: Icons.lock_outline,
                controller: _password,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => Validators.required(v, '密碼'),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 16),
                StickyNote.pink(text: auth.error!, rotation: -0.01),
              ],
              const SizedBox(height: 24),
              RedButton(
                key: const Key('login-submit'),
                label: '登入',
                icon: Icons.login,
                expand: true,
                loading: auth.busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              FileOutlineButton(
                key: const Key('go-register'),
                label: '還沒有證件？註冊新偵探',
                onPaper: true,
                expand: true,
                onPressed: () {
                  auth.clearError();
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
                },
              ),
              const SizedBox(height: 4),
              const Text('密碼以加密方式傳送與儲存。',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkMuted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
