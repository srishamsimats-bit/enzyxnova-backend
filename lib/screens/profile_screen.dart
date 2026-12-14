import 'package:flutter/material.dart';
import '../core/auth_service.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Profile — account details and activity, with the account actions.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  bool _saving = false;

  late final _name = TextEditingController(text: AuthService.name ?? '');
  late final _institution =
      TextEditingController(text: AuthService.institution ?? '');
  late final _researchArea =
      TextEditingController(text: AuthService.researchArea ?? '');
  String _userType = AuthService.userType ?? 'Student';

  bool _statsLoading = true;
  int _analysesCount = 0;
  int _savedCount = 0;
  int _reportsCount = 0;

  static const _userTypes = ['Student', 'Researcher', 'Faculty', 'Industry'];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  @override
  void dispose() {
    for (final c in [_name, _institution, _researchArea]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final data = await ApiService.dashboard();
      final stats = (data['stats'] as Map).cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        _analysesCount = int.tryParse('${stats['analysesCount'] ?? 0}') ?? 0;
        _savedCount = int.tryParse('${stats['savedProteinsCount'] ?? 0}') ?? 0;
        _reportsCount = int.tryParse('${stats['reportsCount'] ?? 0}') ?? 0;
        _statsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  Future<void> _toggleEdit() async {
    if (!_editing) {
      setState(() => _editing = true);
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiService.updateProfile(
        name: _name.text.trim(),
        institution: _institution.text.trim(),
        researchArea: _researchArea.text.trim(),
        userType: _userType,
      );
      if (!mounted) return;
      setState(() {
        _editing = false;
        _saving = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save changes: $e')));
    }
  }

  Future<void> _logOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Palette.white,
        shape: const RoundedRectangleBorder(borderRadius: Radii.card),
        title: const Text('Log out of EnzyXNova?'),
        content: Text('Your analyses and saved proteins stay in your account.',
            style: Theme.of(context).textTheme.bodySmall),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await ApiService
        .logout(); // best-effort; clears the local session either way
    await AuthService.logOut();
    if (mounted)
      Navigator.pushNamedAndRemoveUntil(context, Routes.home, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final email = AuthService.email ?? '';
    final initial = (AuthService.name?.trim().isNotEmpty ?? false)
        ? AuthService.name!.trim().substring(0, 1).toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _toggleEdit,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_editing ? 'Save' : 'Edit'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
          children: [
            Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Palette.teal, Palette.darkTeal],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(initial,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: Insets.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_name.text.isEmpty ? 'Your name' : _name.text,
                          style: t.headlineSmall),
                      const SizedBox(height: 2),
                      Text(email, style: t.bodySmall),
                      const SizedBox(height: 8),
                      EnzyTag(label: _userType, tone: TagTone.lavender),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.l),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: _statsLoading ? '—' : '$_analysesCount',
                    label: 'Analyses run',
                  ),
                ),
                const SizedBox(width: Insets.s),
                Expanded(
                  child: StatTile(
                    value: _statsLoading ? '—' : '$_savedCount',
                    label: 'Saved proteins',
                    accent: Palette.lavender,
                  ),
                ),
                const SizedBox(width: Insets.s),
                Expanded(
                  child: StatTile(
                    value: _statsLoading ? '—' : '$_reportsCount',
                    label: 'Reports',
                    accent: Palette.babyPink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.m),
            EnzyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account details', style: t.titleMedium),
                  const SizedBox(height: Insets.s),
                  if (_editing) ...[
                    _field('Full name', _name),
                    DetailRow(label: 'Email', value: email),
                    const SizedBox(height: Insets.s),
                    _field('Institution', _institution),
                    _field('Research area', _researchArea),
                    Text('User type', style: t.labelLarge),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _userType,
                      items: [
                        for (final type in _userTypes)
                          DropdownMenuItem(value: type, child: Text(type)),
                      ],
                      onChanged: (v) =>
                          setState(() => _userType = v ?? 'Student'),
                    ),
                  ] else ...[
                    DetailRow(
                        label: 'Full name', value: _name.text, emphasise: true),
                    DetailRow(label: 'Email', value: email),
                    DetailRow(
                        label: 'Institution',
                        value: _institution.text.isEmpty
                            ? 'Not set'
                            : _institution.text),
                    DetailRow(
                        label: 'Research area',
                        value: _researchArea.text.isEmpty
                            ? 'Not set'
                            : _researchArea.text),
                    DetailRow(label: 'User type', value: _userType),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Insets.s),
            EnzyCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: Insets.m, vertical: 6),
              child: Column(
                children: [
                  _link(Icons.history_rounded, 'Analysis history',
                      Routes.analysisHistory),
                  const Divider(),
                  _link(Icons.bookmark_outline_rounded, 'Saved proteins',
                      Routes.savedProteins),
                  const Divider(),
                  _link(Icons.description_outlined, 'Reports', Routes.reports),
                  const Divider(),
                  _link(Icons.settings_outlined, 'Settings', Routes.settings),
                ],
              ),
            ),
            const SizedBox(height: Insets.m),
            OutlinedButton.icon(
              onPressed: _logOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.danger,
                side: const BorderSide(color: Palette.danger, width: 1.4),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(bottom: Insets.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(controller: c),
          ],
        ),
      );

  Widget _link(IconData icon, String label, String route) => InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: Palette.darkTeal),
              const SizedBox(width: Insets.s),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 14.8, fontWeight: FontWeight.w600)),
              ),
              const Icon(Icons.chevron_right_rounded, color: Palette.mutedText),
            ],
          ),
        ),
      );
}
