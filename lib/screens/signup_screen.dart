import 'package:flutter/material.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Sign Up — required name, email, password, confirm password;
/// optional institution, research area and user type.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _institution = TextEditingController();
  final _researchArea = TextEditingController();

  String _userType = 'Student';
  bool _obscure = true;
  bool _busy = false;

  static const _userTypes = ['Student', 'Researcher', 'Faculty', 'Industry'];

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _institution, _researchArea]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ApiService.signup(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        institution: _institution.text.trim(),
        researchArea: _researchArea.text.trim(),
        userType: _userType,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, Routes.dashboard, (r) => false);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not create your account: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
            children: [
              Text('Set up your workspace', style: t.displaySmall),
              const SizedBox(height: 6),
              Text('Everything you run stays in your account history.',
                  style: t.bodySmall),
              const SizedBox(height: Insets.l),

              _label(t, 'Full name'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Your name'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Enter your name' : null,
              ),
              const SizedBox(height: Insets.m),

              _label(t, 'Email'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'you@university.edu'),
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

              _label(t, 'Password'),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  hintText: 'At least 8 characters',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                  ),
                ),
                validator: (v) => (v ?? '').length < 8
                    ? 'Use at least 8 characters'
                    : null,
              ),
              const SizedBox(height: Insets.m),

              _label(t, 'Confirm password'),
              TextFormField(
                controller: _confirm,
                obscureText: _obscure,
                decoration: const InputDecoration(hintText: 'Repeat your password'),
                validator: (v) =>
                    v != _password.text ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: Insets.l),

              EnzyCard(
                background: Palette.softLavender,
                borderColor: Palette.lavender,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Optional details', style: t.titleMedium),
                        const SizedBox(width: 8),
                        const EnzyTag(label: 'Can skip', tone: TagTone.neutral),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('These help tailor example proteins to your field.',
                        style: t.bodySmall),
                    const SizedBox(height: Insets.m),

                    _label(t, 'Institution or university'),
                    TextFormField(
                      controller: _institution,
                      decoration: const InputDecoration(hintText: 'e.g. Saveetha Institute'),
                    ),
                    const SizedBox(height: Insets.m),

                    _label(t, 'Research area'),
                    TextFormField(
                      controller: _researchArea,
                      decoration: const InputDecoration(hintText: 'e.g. Enzyme engineering'),
                    ),
                    const SizedBox(height: Insets.m),

                    _label(t, 'User type'),
                    DropdownButtonFormField<String>(
                      value: _userType,
                      items: [
                        for (final type in _userTypes)
                          DropdownMenuItem(value: type, child: Text(type)),
                      ],
                      onChanged: (v) => setState(() => _userType = v ?? 'Student'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Insets.l),

              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('Create account'),
              ),
              const SizedBox(height: Insets.s),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Already registered?', style: t.bodySmall),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, Routes.login),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(TextTheme t, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: t.labelLarge),
      );
}
