import 'package:flutter/material.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// How It Works — four ordered steps, so numbering is genuinely a sequence.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  static const _steps = [
    (
      'Provide input',
      'Paste a protein sequence, enter a PDB ID, upload a structure file, or add '
          'a ligand as SMILES.',
      ['Sequence', 'PDB ID', 'PDB file', 'Ligand', 'SMILES'],
    ),
    (
      'EnzyXNova identifies',
      'The enzyme is matched against reference records to establish what it is '
          'before anything is calculated.',
      ['Identity', 'EC number', 'Organism', 'Structure', 'Known function'],
    ),
    (
      'Analysis runs',
      'Only the modules you selected are executed, each with its own evidence '
          'trail and confidence.',
      ['Thermodynamics', 'Catalytic intelligence'],
    ),
    (
      'Scientific results',
      'Numerical values, visuals, confidence, sources and an interpretation you '
          'can download as a report.',
      ['Values', 'Visuals', 'Confidence', 'Sources', 'Report'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('How it works')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
          children: [
            Text('Four steps from raw input to a report',
                style: t.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Nothing is invented along the way. Where curated data does not '
              'exist, EnzyXNova says so and keeps predictions clearly separate.',
              style: t.bodySmall,
            ),
            const SizedBox(height: Insets.l),

            for (var i = 0; i < _steps.length; i++) ...[
              _StepCard(
                index: i + 1,
                title: _steps[i].$1,
                body: _steps[i].$2,
                tags: _steps[i].$3,
                isLast: i == _steps.length - 1,
              ),
            ],

            const SizedBox(height: Insets.s),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, Routes.signUp),
              child: const Text('Create account'),
            ),
            const SizedBox(height: Insets.s),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, Routes.login),
              child: const Text('Log in'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final int index;
  final String title;
  final String body;
  final List<String> tags;
  final bool isLast;

  const _StepCard({
    required this.index,
    required this.title,
    required this.body,
    required this.tags,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Palette.teal,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text('$index',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            if (!isLast)
              Container(width: 2, height: 96, color: Palette.line),
          ],
        ),
        const SizedBox(width: Insets.s),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? Insets.m : Insets.s),
            child: EnzyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(body, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: Insets.s),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final tag in tags)
                        EnzyTag(label: tag, tone: TagTone.lavender),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
