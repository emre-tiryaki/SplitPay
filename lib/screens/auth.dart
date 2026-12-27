import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/demo_repository.dart';
import '../state.dart';
import '../ui/slip.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(repositoryProvider);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SplitBill(),
                  const SizedBox(height: 32),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Hesabı bölüşün, arkadaş kalın', style: context.text.displaySmall),
                      const SizedBox(height: 12),
                      Text(
                        'Harcamaları yazın. Kimin kime ne kadar ödeyeceğini SplitPay hesaplasın.',
                        style: context.text.bodyLarge?.copyWith(color: context.scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 28),
                      if (repository is DemoRepository) ...[
                        FilledButton(
                          onPressed: () => repository.actAs('deniz'),
                          child: const Text('Demoyu aç'),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Demo modundasın. Örnek verilerle çalışırsın, uygulama kapanınca değişiklikler silinir.',
                          style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
                        ),
                      ] else ...[
                        FilledButton(
                          onPressed: () => context.go('/welcome/register'),
                          child: const Text('Hesap oluştur'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => context.go('/welcome/login'),
                          child: const Text('Giriş yap'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One bill, torn into three.
class _SplitBill extends StatelessWidget {
  const _SplitBill();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      children: [
        const Slip(
          title: 'Adisyon',
          children: [
            SlipRow('2 karışık pide', '520,00 ₺'),
            SlipRow('Mercimek çorbası', '140,00 ₺'),
            SlipRow('3 ayran, 3 çay', '240,00 ₺'),
            SlipRule(),
            SlipRow('Toplam', '900,00 ₺', strong: true),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, name) in const ['Mert', 'Elif', 'Can'].indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
                  child: Transform.rotate(
                    angle: const [-.035, .015, .045][index],
                    child: Slip(
                      children: [
                        Text(name, style: context.text.bodyMedium),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('300 ₺', style: context.text.titleLarge),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

bool _looksLikeEmail(String text) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(text.trim());

String? _checkEmail(String? value) => _looksLikeEmail(value ?? '') ? null : 'Geçerli bir e-posta yaz.';

String? _checkNewPassword(String? value) =>
    (value ?? '').length >= 8 ? null : 'Şifre en az 8 karakter olmalı.';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: FormPage(
      title: 'Giriş yap',
      action: ActionButton(
        'Giriş yap',
        onPressed: () async {
          if (!_form.currentState!.validate()) return;
          await ref.read(repositoryProvider).signIn(_email.text.trim(), _password.text);
        },
      ),
      children: [
        const SizedBox(height: 8),
        _EmailField(controller: _email),
        const SizedBox(height: 16),
        TextFormField(
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Şifre'),
          validator: (value) => (value ?? '').isEmpty ? 'Şifreni yaz.' : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.go('/welcome/forgot'),
            child: const Text('Şifremi unuttum'),
          ),
        ),
      ],
    ),
  );
}

class _EmailField extends StatelessWidget {
  const _EmailField({required this.controller, this.enabled = true});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.emailAddress,
    autocorrect: false,
    autofillHints: const [AutofillHints.email],
    decoration: const InputDecoration(labelText: 'E-posta'),
    validator: _checkEmail,
  );
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final signedIn = await ref
        .read(repositoryProvider)
        .signUp(_name.text.trim(), _email.text.trim(), _password.text);
    if (signedIn || !mounted) return;
    showMessage(context, 'Hesabın hazır. E-postandaki bağlantıyla doğrula, sonra giriş yap.');
    context.go('/welcome/login');
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: FormPage(
      title: 'Hesap oluştur',
      action: ActionButton('Hesap oluştur', onPressed: _submit),
      children: [
        const SizedBox(height: 8),
        TextFormField(
          controller: _name,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(
            labelText: 'Ad soyad',
            helperText: 'Gruptakiler seni bu adla görür.',
            counterText: '',
          ),
          validator: (value) => (value ?? '').trim().isEmpty ? 'Adını yaz.' : null,
        ),
        const SizedBox(height: 16),
        _EmailField(controller: _email),
        const SizedBox(height: 16),
        TextFormField(
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Şifre', helperText: 'En az 8 karakter'),
          validator: _checkNewPassword,
        ),
      ],
    ),
  );
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repository = ref.read(repositoryProvider);
    if (_codeSent) {
      // A valid code also signs the user in, which moves on to the groups.
      await repository.resetPassword(_email.text.trim(), _code.text.trim(), _password.text);
    } else {
      await repository.requestPasswordCode(_email.text.trim());
      if (mounted) setState(() => _codeSent = true);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: FormPage(
      title: 'Şifreni sıfırla',
      action: ActionButton(_codeSent ? 'Şifreyi değiştir' : 'Kod gönder', onPressed: _submit),
      children: [
        Text(
          _codeSent
              ? 'Bu adresle bir hesap varsa kodu gönderdik. Gelen kutunu kontrol et.'
              : 'E-postanı yaz, sana tek kullanımlık bir kod gönderelim.',
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: 16),
        _EmailField(controller: _email, enabled: !_codeSent),
        if (_codeSent) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(labelText: 'Koddaki rakamlar'),
            validator: (value) => (value ?? '').trim().length < 6 ? 'E-postadaki kodu yaz.' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(labelText: 'Yeni şifre', helperText: 'En az 8 karakter'),
            validator: _checkNewPassword,
          ),
        ],
      ],
    ),
  );
}
