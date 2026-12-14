import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'common.dart';
import 'molecule_art.dart';

/// Every module opens as a complete mini-report, never a bare number:
/// result → meaning → scientific details → evidence → confidence → sources
/// → visual → actions.
Future<void> showModuleReport(BuildContext context, ModuleResult r) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.white,
    shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
    builder: (_) => ModuleReportSheet(result: r),
  );
}

class ModuleReportSheet extends StatelessWidget {
  final ModuleResult result;
  const ModuleReportSheet({super.key, required this.result});

  (String, TagTone, IconData) get _evidence => switch (result.evidence) {
        Evidence.experimental =>
          ('Experimental', TagTone.success, Icons.science_outlined),
        Evidence.database => ('Database record', TagTone.teal, Icons.storage_outlined),
        Evidence.computational =>
          ('Computational', TagTone.lavender, Icons.calculate_outlined),
        Evidence.mlPredicted => ('ML predicted', TagTone.pink, Icons.auto_graph),
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (evLabel, evTone, evIcon) = _evidence;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42, height: 4,
            decoration: BoxDecoration(
                color: Palette.line, borderRadius: BorderRadius.circular(4)),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(Insets.m, Insets.m, Insets.m, 0),
              children: [
                Row(
                  children: [
                    Expanded(child: Text(result.title, style: t.headlineSmall)),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close report',
                    ),
                  ],
                ),
                const SizedBox(height: Insets.s),

                // Result
                Container(
                  padding: const EdgeInsets.all(Insets.m),
                  decoration: BoxDecoration(
                    borderRadius: Radii.card,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEAF7F6), Palette.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: Palette.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Result', style: t.bodySmall),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(result.value,
                              style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.6,
                                  color: Palette.darkTeal)),
                          const SizedBox(width: 6),
                          Text(result.unit, style: t.titleMedium),
                        ],
                      ),
                      const SizedBox(height: Insets.s),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          EnzyTag(label: evLabel, tone: evTone, icon: evIcon),
                          if (result.confidence > 0)
                            EnzyTag(
                                label: 'Confidence ${result.confidence}%',
                                tone: TagTone.yellow,
                                icon: Icons.verified_outlined),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.m),

                _block(context, 'What this means', Text(result.plainMeaning, style: t.bodyMedium)),

                if (result.scientificDetails.isNotEmpty)
                  _block(
                    context,
                    'Scientific details',
                    Column(
                      children: [
                        for (final e in result.scientificDetails.entries)
                          DetailRow(label: e.key, value: e.value),
                      ],
                    ),
                  ),

                if (result.table.isNotEmpty)
                  _block(context, 'Data', EnzyTable(rows: result.table)),

                if (result.curve.isNotEmpty)
                  _block(
                    context,
                    'Visual',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MiniCurve(values: result.curve),
                        const SizedBox(height: 8),
                        Text(
                          result.moduleId == 'landscape'
                              ? 'Relative energy across sampled conformational states.'
                              : 'Value progression across the calculation steps.',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),

                if (result.confidence > 0)
                  _block(
                    context,
                    'Confidence',
                    ScoreBar(label: 'Model confidence', value: result.confidence),
                  ),

                if (result.sources.isNotEmpty)
                  _block(
                    context,
                    'Sources',
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in result.sources)
                          EnzyTag(label: s, tone: TagTone.lavender, icon: Icons.link_rounded),
                      ],
                    ),
                  ),

                if (result.interpretation.isNotEmpty)
                  _block(context, 'Interpretation',
                      Text(result.interpretation, style: t.bodyMedium)),

                const SizedBox(height: Insets.s),
              ],
            ),
          ),

          // Actions
          Container(
            padding: EdgeInsets.fromLTRB(
                Insets.m, Insets.s, Insets.m, MediaQuery.of(context).padding.bottom + Insets.s),
            decoration: const BoxDecoration(
              color: Palette.white,
              border: Border(top: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _toast(context, 'Saved to this analysis'),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(width: Insets.s),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _toast(context, 'Report download starts once the backend is connected'),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _block(BuildContext context, String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
