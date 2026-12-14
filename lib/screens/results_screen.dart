import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../data/mock_analysis.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../widgets/common.dart';
import '../widgets/module_report_sheet.dart';
import '../widgets/molecule_art.dart';

/// Results — the seven sections from the app map: Protein Summary,
/// Thermodynamics, Stability, Catalysis, Structure, Ligand, Mutation.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 6, vsync: this);
  AnalysisResult? _live;
  bool _resolvedArgs = false;
  bool _generatingReport = false;
  bool _savingProtein = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedArgs) return;
    _resolvedArgs = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is AnalysisResult) _live = args;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  // Only called once we know _live is set — see the empty-state guard in build().
  ProteinSummary get _protein => _live!.protein;
  ModuleResult? _r(String id) => _live!.modules[id];

  @override
  Widget build(BuildContext context) {
    if (_live == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analysis report')),
        body: SafeArea(
          child: EmptyState(
            icon: Icons.science_outlined,
            title: 'No analysis to show',
            message: 'Run a new analysis, or open one from your history.',
            actionLabel: 'Analysis history',
            onAction: () =>
                Navigator.pushReplacementNamed(context, Routes.analysisHistory),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis report'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, Routes.reports),
            icon: const Icon(Icons.description_outlined),
            tooltip: 'Reports',
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Palette.darkTeal,
          unselectedLabelColor: Palette.mutedText,
          indicatorColor: Palette.teal,
          indicatorWeight: 3,
          dividerColor: Palette.line,
          labelStyle:
              const TextStyle(fontSize: 13.6, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Protein summary'),
            Tab(text: 'Thermodynamics'),
            Tab(text: 'Stability'),
            Tab(text: 'Catalysis'),
            Tab(text: 'Ligand'),
            Tab(text: 'Mutation'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          children: [
            _proteinTab(),
            _thermoTab(),
            _stabilityTab(),
            _catalysisTab(),
            _ligandTab(),
            _mutationTab(),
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
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _savingProtein ? null : _saveProtein,
                icon: _savingProtein
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(_savingProtein ? 'Saving…' : 'Save protein'),
              ),
            ),
            const SizedBox(width: Insets.s),
            Expanded(
              child: FilledButton.icon(
                onPressed: _generatingReport ? null : _generateReport,
                icon: _generatingReport
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(_generatingReport ? 'Preparing…' : 'Report'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(List<Widget> children) => ListView(
        padding:
            const EdgeInsets.fromLTRB(Insets.m, Insets.m, Insets.m, Insets.xl),
        children: children,
      );

  // 1 — Protein summary, plus the overall summary cards.
  Widget _proteinTab() {
    final p = _protein;
    final t = Theme.of(context).textTheme;
    final confidences =
        kModules.map((m) => _r(m.id)?.confidence).whereType<int>().toList();
    final overallConfidence = confidences.isEmpty
        ? 0
        : (confidences.reduce((a, b) => a + b) / confidences.length).round();
    final availableModules = kModules.where((m) => _r(m.id) != null).toList();
    final experimentalShare = availableModules.isEmpty
        ? 0
        : (availableModules
                    .where((m) => _r(m.id)?.evidence == Evidence.experimental)
                    .length /
                availableModules.length *
                100)
            .round();

    return _list([
      Text(p.name.isEmpty ? 'Unidentified protein' : p.name,
          style: t.displaySmall),
      const SizedBox(height: 6),
      Text(
          '${p.organism.isEmpty ? '—' : p.organism} · EC ${p.ecNumber.isEmpty ? '—' : p.ecNumber}',
          style: t.bodySmall),
      const SizedBox(height: Insets.m),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: Insets.s,
        mainAxisSpacing: Insets.s,
        childAspectRatio: 1.3,
        children: [
          StatTile(
              value: _r('stability')?.value ?? '—',
              unit: _r('stability')?.unit ?? '',
              label: 'Stability score',
              onTap: () => _open('stability')),
          StatTile(
              value: _r('binding')?.value ?? '—',
              unit: _r('binding')?.unit ?? '',
              label: 'Binding affinity',
              accent: Palette.babyPink,
              onTap: () => _open('binding')),
          StatTile(
              value: _r('active_site')?.value ?? '—',
              label: 'Active sites',
              accent: Palette.lavender,
              onTap: () => _open('active_site')),
          StatTile(
              value: _r('catalytic_residues')?.value ?? '—',
              label: 'Catalytic residues',
              accent: Palette.sunYellow,
              onTap: () => _open('catalytic_residues')),
        ],
      ),
      const SizedBox(height: Insets.m),
      EnzyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Identity', style: t.titleMedium),
            const SizedBox(height: 6),
            DetailRow(label: 'Protein name', value: p.name, emphasise: true),
            DetailRow(label: 'UniProt ID', value: p.uniprot),
            DetailRow(label: 'PDB ID', value: p.pdbId),
            DetailRow(label: 'EC number', value: p.ecNumber),
            DetailRow(label: 'Organism', value: p.organism),
            DetailRow(label: 'Sequence length', value: '${p.length} residues'),
            DetailRow(label: 'Chains', value: '${p.chains}'),
            DetailRow(label: 'Ligand', value: p.ligand),
          ],
        ),
      ),
      const SizedBox(height: Insets.s),
      EnzyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Overall confidence', style: t.titleMedium),
            const SizedBox(height: Insets.s),
            ScoreBar(
                label: 'Combined across modules', value: overallConfidence),
            const SizedBox(height: Insets.s),
            ScoreBar(
                label: 'Experimental data coverage',
                value: experimentalShare,
                color: Palette.darkTeal),
            const SizedBox(height: Insets.s),
            Text(
              'Thermodynamic state: favourable. Values marked predicted are '
              'never merged with experimental measurements.',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    ]);
  }

  // 2 — Thermodynamics: ΔG, ΔH, ΔS, energy landscape.
  Widget _thermoTab() {
    return _list([
      const SectionHeader(
        title: 'Thermodynamics',
        subtitle: 'Tap any value to open its full mini-report.',
      ),
      const SizedBox(height: Insets.m),
      for (final id in ['dg', 'dh', 'ds'])
        if (_r(id) != null) _resultRow(_r(id)!),
      const SizedBox(height: Insets.s),
      if (_r('landscape') != null) ...[
        EnzyCard(
          onTap: () => _open('landscape'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Energy landscape',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  EnzyTag(
                    label: '${_r('landscape')!.value} ${_r('landscape')!.unit}'
                        .trim(),
                    tone: TagTone.lavender,
                  ),
                ],
              ),
              const SizedBox(height: Insets.s),
              MiniCurve(values: _r('landscape')!.curve, height: 140),
              const SizedBox(height: 8),
              Text(
                _r('landscape')!.plainMeaning.isEmpty
                    ? 'Energy landscape generated for this input.'
                    : _r('landscape')!.plainMeaning,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ]);
  }

  // 3 — Stability breakdown.
  Widget _stabilityTab() {
    final r = _r('stability');
    if (r == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;

    return _list([
      EnzyCard(
        background: const Color(0xFFEAF7F6),
        borderColor: const Color(0xFFCCE9E7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Overall stability score', style: t.bodySmall),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(r.value,
                    style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -2,
                        color: Palette.darkTeal)),
                const SizedBox(width: 4),
                Text(r.unit.isEmpty ? '/100' : r.unit, style: t.titleMedium),
                const SizedBox(width: Insets.s),
                EnzyTag(
                  label: r.scientificDetails['Classification'] ??
                      (num.tryParse(r.value) != null && num.parse(r.value) >= 60
                          ? 'Stable'
                          : 'Needs review'),
                  tone: TagTone.success,
                ),
              ],
            ),
            const SizedBox(height: Insets.s),
            Text(
              r.plainMeaning.isEmpty
                  ? 'Stability score generated for this input.'
                  : r.plainMeaning,
              style: t.bodySmall,
            ),
          ],
        ),
      ),
      const SizedBox(height: Insets.m),
      Text('Breakdown', style: t.titleMedium),
      const SizedBox(height: Insets.s),
      EnzyCard(child: EnzyTable(rows: r.table)),
      const SizedBox(height: Insets.s),
      EnzyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Score build-up', style: t.titleMedium),
            const SizedBox(height: Insets.s),
            MiniCurve(values: r.curve, height: 120),
          ],
        ),
      ),
      const SizedBox(height: Insets.s),
      OutlinedButton(
        onPressed: () => _open('stability'),
        child: const Text('Open full stability report'),
      ),
    ]);
  }

  // 4 — Catalysis: active site + catalytic residues.
  Widget _catalysisTab() {
    final t = Theme.of(context).textTheme;
    return _list([
      const SectionHeader(
        title: 'Catalysis',
        subtitle: 'Curated evidence and predictions are kept apart.',
      ),
      const SizedBox(height: Insets.m),
      if (_r('active_site') != null) ...[
        EnzyCard(
          onTap: () => _open('active_site'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Active site', style: t.titleMedium)),
                  EnzyTag(
                    label: _r('active_site')!.evidence == Evidence.experimental
                        ? 'Curated'
                        : 'Predicted',
                    tone: _r('active_site')!.evidence == Evidence.experimental
                        ? TagTone.success
                        : TagTone.lavender,
                  ),
                ],
              ),
              const SizedBox(height: Insets.s),
              EnzyTable(rows: _r('active_site')!.table),
            ],
          ),
        ),
        const SizedBox(height: Insets.s),
      ],
      if (_r('catalytic_residues') != null)
        EnzyCard(
          onTap: () => _open('catalytic_residues'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text('Catalytic residues', style: t.titleMedium)),
                  EnzyTag(
                    label: '${_r('catalytic_residues')!.value} '
                            '${_r('catalytic_residues')!.unit}'
                        .trim(),
                    tone: TagTone.teal,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _r('catalytic_residues')!.plainMeaning.isEmpty
                    ? 'Rows marked predicted have no curated experimental support.'
                    : _r('catalytic_residues')!.plainMeaning,
                style: t.bodySmall,
              ),
              const SizedBox(height: Insets.s),
              EnzyTable(rows: _r('catalytic_residues')!.table),
            ],
          ),
        ),
    ]);
  }

  // 6 — Ligand and binding.
  Widget _ligandTab() {
    final r = _r('binding');
    if (r == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;

    return _list([
      const SectionHeader(
        title: 'Ligand',
        subtitle: 'Identity, affinity and the residues involved.',
      ),
      const SizedBox(height: Insets.m),
      EnzyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ligand identity', style: t.titleMedium),
            const SizedBox(height: 6),
            DetailRow(
              label: 'Name',
              value: r.scientificDetails['Ligand'] ??
                  (_protein.ligand.isEmpty ? 'Not specified' : _protein.ligand),
              emphasise: true,
            ),
            if (r.scientificDetails['Source'] != null)
              DetailRow(label: 'Source', value: r.scientificDetails['Source']!),
            if (r.scientificDetails['SMILES'] != null)
              DetailRow(label: 'SMILES', value: r.scientificDetails['SMILES']!),
          ],
        ),
      ),
      const SizedBox(height: Insets.s),
      EnzyCard(
        onTap: () => _open('binding'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Binding affinity', style: t.titleMedium),
            const SizedBox(height: Insets.s),
            Row(
              children: [
                Expanded(
                  child: _kv(t, 'Predicted ${r.title}',
                      '${r.value} ${r.unit}'.trim(), TagTone.pink, 'Predicted'),
                ),
                const SizedBox(width: Insets.s),
                Expanded(
                  child: _kv(
                      t,
                      'Measured value',
                      r.scientificDetails['Experimental affinity'] ??
                          r.scientificDetails['Measured Kd'] ??
                          'Not available',
                      TagTone.success,
                      'Experimental'),
                ),
              ],
            ),
            const SizedBox(height: Insets.m),
            MiniCurve(values: r.curve, color: Palette.babyPink, height: 120),
            const SizedBox(height: Insets.s),
            DetailRow(
                label: 'Binding residues',
                value:
                    r.scientificDetails['Binding residues'] ?? 'Not reported'),
            ScoreBar(label: 'Model confidence', value: r.confidence),
          ],
        ),
      ),
    ]);
  }

  // 7 — Mutation impact.
  Widget _mutationTab() {
    final r = _r('mutation');
    if (r == null) {
      return const EmptyState(
        icon: Icons.change_circle_outlined,
        title: 'Mutation not run',
        message: 'Mutation impact wasn\'t included in this analysis.',
      );
    }
    final t = Theme.of(context).textTheme;

    return _list([
      const SectionHeader(
        title: 'Mutation',
        subtitle: 'Effect of the point mutation you entered.',
      ),
      const SizedBox(height: Insets.m),
      EnzyCard(
        background: Palette.softPink,
        borderColor: Palette.babyPink,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(r.scientificDetails['Mutation'] ?? 'Mutation',
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6)),
                const SizedBox(width: Insets.s),
                EnzyTag(
                  label: r.scientificDetails['Classification'] ??
                      (r.value.trim().startsWith('-')
                          ? 'Stabilising'
                          : 'Destabilising'),
                  tone: TagTone.danger,
                ),
              ],
            ),
            const SizedBox(height: Insets.s),
            DetailRow(
                label: 'Wild-type',
                value:
                    r.scientificDetails['Wild-type residue'] ?? 'Not reported'),
            DetailRow(
                label: 'Mutant',
                value: r.scientificDetails['Mutant residue'] ?? 'Not reported'),
            DetailRow(
                label: 'Position',
                value: r.scientificDetails['Position'] ?? 'Not reported'),
            DetailRow(
                label: 'ΔΔG',
                value: '${r.value} ${r.unit}'.trim(),
                emphasise: true),
            DetailRow(
                label: 'Functional effect',
                value: r.scientificDetails['Predicted functional effect'] ??
                    'Not reported'),
          ],
        ),
      ),
      const SizedBox(height: Insets.s),
      EnzyCard(child: EnzyTable(rows: r.table)),
      const SizedBox(height: Insets.s),
      EnzyCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Interpretation', style: t.titleMedium),
            const SizedBox(height: 6),
            Text(r.interpretation, style: t.bodyMedium),
          ],
        ),
      ),
      const SizedBox(height: Insets.s),
      OutlinedButton(
        onPressed: () => _open('mutation'),
        child: const Text('Open full mutation report'),
      ),
    ]);
  }

  /// Best-effort residue highlights for the 3D viewer, parsed from the
  /// active-site table Groq returned (Residue, Position, ...). Falls back
  /// to no highlights if the shape doesn't match — the viewer still works.

  Widget _kv(
      TextTheme t, String label, String value, TagTone tone, String tag) {
    return Container(
      padding: const EdgeInsets.all(Insets.s),
      decoration: BoxDecoration(
        color: Palette.lightBg,
        borderRadius: Radii.field,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.bodySmall),
          const SizedBox(height: 4),
          Text(value,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          EnzyTag(label: tag, tone: tone),
        ],
      ),
    );
  }

  Widget _resultRow(ModuleResult r) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s),
      child: EnzyCard(
        onTap: () => _open(r.moduleId),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.title, style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text(r.plainMeaning,
                      style: t.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: Insets.s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(r.value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: Palette.darkTeal)),
                Text(r.unit, style: t.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateReport() async {
    setState(() => _generatingReport = true);
    try {
      final modules = {
        for (final m in kModules)
          if (_r(m.id) != null) m.id: _r(m.id)!,
      };
      if (modules.isEmpty) {
        _toast('No module results to put in a report yet.');
        return;
      }
      final bytes = await PdfReportService.generateAndShare(
          protein: _protein, modules: modules);

      // Record it so it shows up on the Reports screen too — best-effort,
      // doesn't block the share sheet the person already sees.
      try {
        await ApiService.saveReport(
          analysisCode: _live?.code,
          title:
              '${_protein.name.isEmpty ? 'Untitled protein' : _protein.name} — analysis report',
          proteinName: _protein.name,
          format: 'PDF',
          size: PdfReportService.formatSize(bytes),
        );
      } catch (_) {
        // Not fatal — the PDF was already generated and shared.
      }
    } catch (e, st) {
      // ignore: avoid_print
      print('PDF report failed: $e\n$st');
      if (mounted) _toast('Could not generate the report: $e');
    } finally {
      if (mounted) setState(() => _generatingReport = false);
    }
  }

  Future<void> _saveProtein() async {
    setState(() => _savingProtein = true);
    try {
      await ApiService.saveProtein(
        name: _protein.name.isEmpty ? 'Unidentified protein' : _protein.name,
        pdbId: _protein.pdbId,
        organism: _protein.organism,
        enzymeClass: _enzymeClassFromEc(_protein.ecNumber),
      );
      if (mounted) _toast('Protein saved to your library');
    } catch (e) {
      if (mounted) _toast('Could not save this protein: $e');
    } finally {
      if (mounted) setState(() => _savingProtein = false);
    }
  }

  // EC number's first digit names the enzyme class — e.g. "3.2.1.17" -> Hydrolase.
  static const _ecClasses = {
    '1': 'Oxidoreductase',
    '2': 'Transferase',
    '3': 'Hydrolase',
    '4': 'Lyase',
    '5': 'Isomerase',
    '6': 'Ligase',
    '7': 'Translocase',
  };

  String _enzymeClassFromEc(String ecNumber) {
    final parts = ecNumber.trim().split('.');
    if (parts.isEmpty || parts.first.isEmpty) return '';
    return _ecClasses[parts.first] ?? '';
  }

  void _open(String id) {
    final r = _r(id);
    if (r != null) showModuleReport(context, r);
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}
