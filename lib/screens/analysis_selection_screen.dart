import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../data/mock_analysis.dart';
import '../widgets/common.dart';

/// Analysis Selection — Thermodynamics and Catalytic Intelligence groups
/// exactly as in the app map.
class AnalysisSelectionScreen extends StatefulWidget {
  const AnalysisSelectionScreen({super.key});

  @override
  State<AnalysisSelectionScreen> createState() =>
      _AnalysisSelectionScreenState();
}

class _AnalysisSelectionScreenState extends State<AnalysisSelectionScreen> {
  final _selected = <String>{'dg', 'stability', 'active_site', 'binding'};
  final _mutation = TextEditingController(text: 'A123V');

  @override
  void dispose() {
    _mutation.dispose();
    super.dispose();
  }

  List<AnalysisModule> _group(String name) =>
      kModules.where((m) => m.group == name).toList();

  void _toggleGroup(String group) {
    final ids = _group(group).map((m) => m.id).toSet();
    setState(() {
      if (ids.every(_selected.contains)) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
  }

  void _run(AnalysisInput? input) {
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one analysis to run')),
      );
      return;
    }
    Navigator.pushNamed(context, Routes.processing, arguments: {
      'input': input,
      'modules': _selected.toList(),
      'mutation': _mutation.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final input = ModalRoute.of(context)?.settings.arguments as AnalysisInput?;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose your analysis')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
          children: [
            _InputSummary(input: input),
            const SizedBox(height: Insets.m),

            _GroupHeader(
              title: 'Thermodynamics',
              icon: Icons.thermostat_rounded,
              accent: Palette.teal,
              selectedCount:
                  _group('Thermodynamics').where((m) => _selected.contains(m.id)).length,
              total: _group('Thermodynamics').length,
              onToggleAll: () => _toggleGroup('Thermodynamics'),
            ),
            const SizedBox(height: Insets.s),
            for (final m in _group('Thermodynamics')) _moduleTile(m),

            const SizedBox(height: Insets.m),
            _GroupHeader(
              title: 'Catalytic Intelligence',
              icon: Icons.hub_outlined,
              accent: const Color(0xFFB0517A),
              selectedCount: _group('Catalytic Intelligence')
                  .where((m) => _selected.contains(m.id))
                  .length,
              total: _group('Catalytic Intelligence').length,
              onToggleAll: () => _toggleGroup('Catalytic Intelligence'),
            ),
            const SizedBox(height: Insets.s),
            for (final m in _group('Catalytic Intelligence')) _moduleTile(m),

            if (_selected.contains('mutation')) ...[
              const SizedBox(height: Insets.s),
              EnzyCard(
                background: Palette.softPink,
                borderColor: Palette.babyPink,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mutation to test', style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text('Format: wild-type residue, position, mutant residue.',
                        style: t.bodySmall),
                    const SizedBox(height: Insets.s),
                    TextField(
                      controller: _mutation,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(hintText: 'A123V'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(Insets.m, Insets.s, Insets.m,
            MediaQuery.of(context).padding.bottom + Insets.s),
        decoration: const BoxDecoration(
          color: Palette.white,
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${_selected.length} of ${kModules.length} analyses selected',
              style: t.bodySmall,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _run(input),
              child: const Text('Run analysis'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moduleTile(AnalysisModule m) {
    final on = _selected.contains(m.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s),
      child: EnzyCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderColor: on ? Palette.teal : Palette.line,
        onTap: () => setState(() => on ? _selected.remove(m.id) : _selected.add(m.id)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(m.subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Checkbox(
              value: on,
              activeColor: Palette.teal,
              onChanged: (v) => setState(
                  () => (v ?? false) ? _selected.add(m.id) : _selected.remove(m.id)),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputSummary extends StatelessWidget {
  final AnalysisInput? input;
  const _InputSummary({required this.input});

  String get _kindLabel => switch (input?.kind) {
        InputKind.sequence => 'Protein sequence',
        InputKind.structureFile => 'Structure file',
        InputKind.pdbId => 'PDB ID',
        InputKind.ligand => 'Ligand',
        null => 'Demo input',
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return EnzyCard(
      background: const Color(0xFFEAF7F6),
      borderColor: const Color(0xFFCCE9E7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Palette.success, size: 18),
              const SizedBox(width: 8),
              Text('Input accepted', style: t.titleMedium),
            ],
          ),
          const SizedBox(height: Insets.s),
          DetailRow(label: 'Input type', value: _kindLabel),
          if ((input?.proteinLabel ?? '').isNotEmpty)
            DetailRow(label: 'Protein', value: input!.proteinLabel, emphasise: true),
          if ((input?.pdbId ?? '').isNotEmpty)
            DetailRow(label: 'PDB ID', value: input!.pdbId),
          if ((input?.structureFileName ?? '').isNotEmpty)
            DetailRow(label: 'File', value: input!.structureFileName),
          if ((input?.ligandName ?? '').isNotEmpty)
            DetailRow(label: 'Ligand', value: input!.ligandName),
          if ((input?.ligandSmiles ?? '').isNotEmpty)
            DetailRow(label: 'SMILES', value: input!.ligandSmiles),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final int selectedCount;
  final int total;
  final VoidCallback onToggleAll;

  const _GroupHeader({
    required this.title,
    required this.icon,
    required this.accent,
    required this.selectedCount,
    required this.total,
    required this.onToggleAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: accent),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              Text('$selectedCount of $total selected',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        TextButton(
          onPressed: onToggleAll,
          child: Text(selectedCount == total ? 'Clear' : 'Select all'),
        ),
      ],
    );
  }
}
