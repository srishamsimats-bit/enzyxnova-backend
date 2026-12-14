import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../data/examples.dart';
import '../widgets/common.dart';

/// Example Library — 10+ ready enzymes for users without their own data.
class ExampleLibraryScreen extends StatefulWidget {
  const ExampleLibraryScreen({super.key});

  @override
  State<ExampleLibraryScreen> createState() => _ExampleLibraryScreenState();
}

class _ExampleLibraryScreenState extends State<ExampleLibraryScreen> {
  String _query = '';
  String _filter = 'All';

  static const _filters = ['All', 'Hydrolase', 'Oxidoreductase', 'Lyase'];

  List<ExampleProtein> get _visible {
    return kExampleProteins.where((e) {
      final matchesFilter =
          _filter == 'All' || e.enzymeClass.contains(_filter);
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.pdbId.toLowerCase().contains(q) ||
          e.organism.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _use(ExampleProtein e) {
    final input = AnalysisInput(
      kind: InputKind.pdbId,
      sequence: e.sequence,
      pdbId: e.pdbId,
      ligandName: e.ligand,
      proteinLabel: e.name,
    );
    Navigator.pushNamed(context, Routes.analysisSelection, arguments: input);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final items = _visible;

    return Scaffold(
      appBar: AppBar(title: const Text('Example library')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${kExampleProteins.length} enzymes across enzyme classes',
                      style: t.bodySmall),
                  const SizedBox(height: Insets.s),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search name, PDB ID or organism',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: Insets.s),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters) ...[
                          ChoiceChip(
                            label: Text(f),
                            selected: _filter == f,
                            selectedColor: Palette.teal.withValues(alpha: 0.16),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching example',
                      message: 'Clear the search or pick a different enzyme class.',
                      actionLabel: 'Clear filters',
                      onAction: () => setState(() {
                        _query = '';
                        _filter = 'All';
                      }),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                          Insets.m, Insets.xs, Insets.m, Insets.xl),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: Insets.s),
                      itemBuilder: (_, i) => _ExampleCard(
                        example: items[i],
                        onUse: () => _use(items[i]),
                        onDetails: () => _showDetails(items[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(ExampleProtein e) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.white,
      shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(Insets.m, Insets.m, Insets.m,
            MediaQuery.of(context).padding.bottom + Insets.m),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.name, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(e.description, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Insets.m),
              DetailRow(label: 'Enzyme class', value: e.enzymeClass),
              DetailRow(label: 'Organism', value: e.organism),
              DetailRow(label: 'PDB ID', value: e.pdbId, emphasise: true),
              DetailRow(label: 'Example ligand', value: e.ligand),
              const SizedBox(height: Insets.s),
              Text('Sequence', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Insets.s),
                decoration: BoxDecoration(
                  color: Palette.lightBg,
                  borderRadius: Radii.field,
                  border: Border.all(color: Palette.line),
                ),
                child: Text(e.sequence,
                    style: const TextStyle(fontSize: 12.5, height: 1.6, letterSpacing: 0.5)),
              ),
              const SizedBox(height: Insets.m),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  _use(e);
                },
                child: const Text('Use this example'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  final ExampleProtein example;
  final VoidCallback onUse;
  final VoidCallback onDetails;

  const _ExampleCard({
    required this.example,
    required this.onUse,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return EnzyCard(
      onTap: onDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(example.name, style: t.titleMedium)),
              EnzyTag(label: 'PDB ${example.pdbId}', tone: TagTone.teal),
            ],
          ),
          const SizedBox(height: 4),
          Text('${example.enzymeClass} · ${example.organism}', style: t.bodySmall),
          const SizedBox(height: Insets.s),
          Text(example.description, style: t.bodySmall, maxLines: 2,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: Insets.s),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in example.recommended.take(3))
                EnzyTag(label: r, tone: TagTone.lavender),
            ],
          ),
          const SizedBox(height: Insets.s),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDetails,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44)),
                  child: const Text('Details'),
                ),
              ),
              const SizedBox(width: Insets.s),
              Expanded(
                child: FilledButton(
                  onPressed: onUse,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44)),
                  child: const Text('Use'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
