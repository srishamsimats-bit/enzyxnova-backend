import 'package:flutter/material.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Login — email, password, remember session.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ApiService.login(
        email: _email.text.trim(),
        password: _password.text,
        remember: _remember,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, Routes.dashboard, (r) => false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not log in: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Log in')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding:
                const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
            children: [
              const EnzyLogo(size: 22),
              const SizedBox(height: Insets.l),
              Text('Welcome back', style: t.displaySmall),
              const SizedBox(height: 6),
              Text('Your analyses, saved proteins and reports are waiting.',
                  style: t.bodySmall),
              const SizedBox(height: Insets.l),
              Text('Email', style: t.labelLarge),
              const SizedBox(height: 8),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration:
                    const InputDecoration(hintText: 'you@university.edu'),
                validator: (v) {
                  final value = (v ?? '').trim();
                  if (value.isEmpty) return 'Enter your email address';
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'That does not look like an email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: Insets.m),
              Text('Password', style: t.labelLarge),
              const SizedBox(height: 8),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  hintText: 'Your password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                  ),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Enter your password' : null,
              ),
              const SizedBox(height: Insets.s),
              Row(
                children: [
                  Checkbox(
                    value: _remember,
                    activeColor: Palette.teal,
                    onChanged: (v) => setState(() => _remember = v ?? false),
                  ),
                  Expanded(
                    child: Text('Keep me signed in on this device',
                        style: t.bodySmall),
                  ),
                ],
              ),
              const SizedBox(height: Insets.s),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('Log in'),
              ),
              const SizedBox(height: Insets.m),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('No account yet?', style: t.bodySmall),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, Routes.signUp),
                    child: const Text('Create one'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
