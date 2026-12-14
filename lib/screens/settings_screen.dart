import 'package:flutter/material.dart';
import '../core/auth_service.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Settings — analysis defaults, units and data preferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _energyUnit = 'kJ/mol';
  String _temperature = '298.15 K (25 °C)';
  bool _showPredicted = true;
  bool _preferExperimental = true;
  bool _autoSaveAnalyses = true;
  bool _notifyOnFinish = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
          children: [
            Text('Analysis defaults', style: t.headlineSmall),
            const SizedBox(height: Insets.s),
            EnzyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Energy unit', style: t.labelLarge),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _energyUnit,
                    items: const [
                      DropdownMenuItem(value: 'kJ/mol', child: Text('kJ/mol')),
                      DropdownMenuItem(
                          value: 'kcal/mol', child: Text('kcal/mol')),
                    ],
                    onChanged: (v) =>
                        setState(() => _energyUnit = v ?? 'kJ/mol'),
                  ),
                  const SizedBox(height: Insets.m),
                  Text('Reference temperature', style: t.labelLarge),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _temperature,
                    items: const [
                      DropdownMenuItem(
                          value: '298.15 K (25 °C)',
                          child: Text('298.15 K (25 °C)')),
                      DropdownMenuItem(
                          value: '310.15 K (37 °C)',
                          child: Text('310.15 K (37 °C)')),
                      DropdownMenuItem(
                          value: '273.15 K (0 °C)',
                          child: Text('273.15 K (0 °C)')),
                    ],
                    onChanged: (v) =>
                        setState(() => _temperature = v ?? '298.15 K (25 °C)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.m),
            Text('Data handling', style: t.headlineSmall),
            const SizedBox(height: Insets.s),
            EnzyCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: Insets.s, vertical: 4),
              child: Column(
                children: [
                  _toggle(
                    'Show computational predictions',
                    'When off, only experimental and database values appear.',
                    _showPredicted,
                    (v) => setState(() => _showPredicted = v),
                  ),
                  const Divider(),
                  _toggle(
                    'Prefer experimental values',
                    'Experimental numbers lead; predictions sit beside them.',
                    _preferExperimental,
                    (v) => setState(() => _preferExperimental = v),
                  ),
                  const Divider(),
                  _toggle(
                    'Save every analysis to history',
                    'Turn off to run without keeping a record.',
                    _autoSaveAnalyses,
                    (v) => setState(() => _autoSaveAnalyses = v),
                  ),
                  const Divider(),
                  _toggle(
                    'Notify me when a run finishes',
                    'Useful for long structural analyses.',
                    _notifyOnFinish,
                    (v) => setState(() => _notifyOnFinish = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.m),
            Text('About', style: t.headlineSmall),
            const SizedBox(height: Insets.s),
            EnzyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EnzyLogo(size: 18),
                  const SizedBox(height: Insets.s),
                  Text(
                    'AI-powered enzyme intelligence and bioinformatics platform.',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: Insets.s),
                  const DetailRow(label: 'Version', value: '1.0'),
                  const SizedBox(height: Insets.s),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      EnzyTag(label: 'UniProt', tone: TagTone.lavender),
                      EnzyTag(label: 'RCSB PDB', tone: TagTone.lavender),
                      EnzyTag(label: 'BRENDA', tone: TagTone.lavender),
                      EnzyTag(label: 'M-CSA', tone: TagTone.lavender),
                      EnzyTag(label: 'PubChem', tone: TagTone.lavender),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Insets.m),
            OutlinedButton.icon(
              onPressed: () async {
                await ApiService
                    .logout(); // best-effort; clears the local session either way
                await AuthService.logOut();
                if (context.mounted) {
                  Navigator.pushNamedAndRemoveUntil(
                      context, Routes.home, (r) => false);
                }
              },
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

  Widget _toggle(
      String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile.adaptive(
      value: value,
      onChanged: onChanged,
      activeColor: Palette.teal,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      title: Text(title,
          style: const TextStyle(fontSize: 14.6, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
