import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Saved Proteins — the user's own shortlist, ready to re-run.
class SavedProteinsScreen extends StatefulWidget {
  const SavedProteinsScreen({super.key});

  @override
  State<SavedProteinsScreen> createState() => _SavedProteinsScreenState();
}

class _SavedProteinsScreenState extends State<SavedProteinsScreen> {
  bool _loading = true;
  String? _error;
  List<SavedProtein> _saved = const [];
  int? _removingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final saved = await ApiService.listSavedProteins();
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _remove(SavedProtein p) async {
    setState(() => _removingId = p.id);
    try {
      await ApiService.deleteSavedProtein(p.id);
      if (!mounted) return;
      setState(() {
        _saved = _saved.where((x) => x.id != p.id).toList();
        _removingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed ${p.name} from saved proteins')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _removingId = null);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not remove ${p.name}: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved proteins')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load saved proteins',
                    message: _error!,
                    actionLabel: 'Try again',
                    onAction: _load,
                  )
                : _saved.isEmpty
                    ? EmptyState(
                        icon: Icons.bookmark_outline_rounded,
                        title: 'Nothing saved yet',
                        message:
                            'Save a protein from any results screen to keep it here for '
                            'quick re-analysis.',
                        actionLabel: 'Browse examples',
                        onAction: () => Navigator.pushNamed(context, Routes.exampleLibrary),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
                          itemCount: _saved.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: Insets.s),
                          itemBuilder: (_, i) {
                            if (i == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: Insets.xs),
                                child: Text('${_saved.length} proteins in your library',
                                    style: t.bodySmall),
                              );
                            }
                            final p = _saved[i - 1];
                            final removing = _removingId == p.id;

                            return EnzyCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: Palette.softLavender,
                                          borderRadius: BorderRadius.circular(13),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          p.name.isEmpty ? '?' : p.name.substring(0, 1),
                                          style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: Palette.darkTeal),
                                        ),
                                      ),
                                      const SizedBox(width: Insets.s),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.name, style: t.titleMedium),
                                            Text(
                                              [
                                                if (p.enzymeClass.isNotEmpty) p.enzymeClass,
                                                if (p.organism.isNotEmpty) p.organism,
                                              ].join(' · '),
                                              style: t.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (p.pdbId.isNotEmpty)
                                        EnzyTag(label: 'PDB ${p.pdbId}', tone: TagTone.teal),
                                    ],
                                  ),
                                  const SizedBox(height: Insets.s),
                                  Text('Saved ${_date(p.savedAt)}', style: t.bodySmall),
                                  const SizedBox(height: Insets.s),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton(
                                          onPressed: () => Navigator.pushNamed(
                                              context, Routes.analysisSelection,
                                              arguments: AnalysisInput(
                                                kind: InputKind.pdbId,
                                                pdbId: p.pdbId,
                                                proteinLabel: p.name,
                                              )),
                                          style: FilledButton.styleFrom(
                                              minimumSize: const Size.fromHeight(42)),
                                          child: const Text('Analyse again'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        onPressed: removing ? null : () => _remove(p),
                                        icon: removing
                                            ? const SizedBox(
                                                width: 18, height: 18,
                                                child: CircularProgressIndicator(strokeWidth: 2))
                                            : const Icon(Icons.bookmark_remove_outlined),
                                        color: Palette.mutedText,
                                        tooltip: 'Remove from saved',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}
