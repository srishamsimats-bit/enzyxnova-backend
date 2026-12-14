import 'package:flutter/material.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/molecule_art.dart';

/// Home — explains what EnzyXNova does in the first screenful.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const EnzyLogo(),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushNamed(context, Routes.howItWorks),
            child: const Text('How it works'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.m, Insets.s, Insets.m, Insets.xl),
          children: [
            const HelixArt(height: 210),
            const SizedBox(height: Insets.l),

            Text('Decode your enzyme.\nUnderstand its intelligence.',
                style: t.displaySmall),
            const SizedBox(height: Insets.s),
            Text(
              'Analyse enzyme sequences, structures and ligands with integrated '
              'bioinformatics, structural and thermodynamic intelligence.',
              style: t.bodyMedium?.copyWith(color: Palette.mutedText),
            ),
            const SizedBox(height: Insets.l),

            FilledButton(
              onPressed: () => Navigator.pushNamed(context, Routes.signUp),
              child: const Text('Create account'),
            ),
            const SizedBox(height: Insets.s),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, Routes.login),
              child: const Text('Log in'),
            ),
            const SizedBox(height: Insets.m),

            _WhatItReads(),
            const SizedBox(height: Insets.m),
            _Capabilities(),
            const SizedBox(height: Insets.m),

            EnzyCard(
              background: Palette.softLavender,
              borderColor: Palette.lavender,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Already have an account?', style: t.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Log in to run analyses, browse the example library and keep '
                    'your saved proteins and reports in one place.',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: Insets.s),
                  OutlinedButton(
                    onPressed: () => Navigator.pushNamed(context, Routes.login),
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatItReads extends StatelessWidget {
  static const _inputs = [
    ('Protein sequence', 'Paste FASTA or raw amino acids', Icons.abc_rounded),
    ('Protein structure', 'Upload a PDB or mmCIF file', Icons.upload_file_outlined),
    ('PDB ID', 'Fetch a structure by its four-character ID', Icons.tag_rounded),
    ('Ligand', 'SMILES, a file, or a chemical search', Icons.medication_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return EnzyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What you can feed it',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Insets.s),
          for (final (title, sub, icon) in _inputs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Palette.teal.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 17, color: Palette.darkTeal),
                  ),
                  const SizedBox(width: Insets.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 14.5, fontWeight: FontWeight.w700)),
                        Text(sub, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Capabilities extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: EnzyCard(
            background: const Color(0xFFEAF7F6),
            borderColor: const Color(0xFFCCE9E7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.thermostat_rounded, color: Palette.darkTeal),
                const SizedBox(height: 10),
                Text('Thermodynamics',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('ΔG, ΔH, ΔS, stability and the energy landscape.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(width: Insets.s),
        Expanded(
          child: EnzyCard(
            background: Palette.softPink,
            borderColor: Palette.babyPink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.hub_outlined, color: Color(0xFFB0517A)),
                const SizedBox(height: 10),
                Text('Catalytic intelligence',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('Active sites, pockets, binding and mutation effects.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
