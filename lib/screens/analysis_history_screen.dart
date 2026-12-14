import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../widgets/common.dart';

/// Analysis History — open, view, download or delete a past run.
class AnalysisHistoryScreen extends StatefulWidget {
  const AnalysisHistoryScreen({super.key});

  @override
  State<AnalysisHistoryScreen> createState() => _AnalysisHistoryScreenState();
}

class _AnalysisHistoryScreenState extends State<AnalysisHistoryScreen> {
  bool _loading = true;
  String? _error;
  List<AnalysisRecord> _records = const [];
  String _query = '';
  String? _busyId; // the record currently being opened/downloaded/deleted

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
      final records = await ApiService.listAnalyses();
      if (!mounted) return;
      setState(() {
        _records = records;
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

  List<AnalysisRecord> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _records;
    return _records
        .where((r) =>
            r.proteinName.toLowerCase().contains(q) ||
            r.id.toLowerCase().contains(q) ||
            r.pdbId.toLowerCase().contains(q))
        .toList();
  }

  String _stamp(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} · '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _open(AnalysisRecord r) async {
    setState(() => _busyId = r.id);
    try {
      final result = await ApiService.analysisDetail(r.id);
      if (!mounted) return;
      await Navigator.pushNamed(context, Routes.results, arguments: result);
    } catch (e) {
      if (mounted) _toast('Could not open this analysis: $e');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _downloadReport(AnalysisRecord r) async {
    setState(() => _busyId = r.id);
    try {
      final result = await ApiService.analysisDetail(r.id);
      final bytes = await PdfReportService.generateAndShare(
        protein: result.protein,
        modules: result.modules,
      );
      try {
        await ApiService.saveReport(
          analysisCode: r.id,
          title: '${r.proteinName} — analysis report',
          proteinName: r.proteinName,
          format: 'PDF',
          size: PdfReportService.formatSize(bytes),
        );
      } catch (_) {
        // Report generation already succeeded; recording it is best-effort.
      }
    } catch (e) {
      if (mounted) _toast('Could not generate the report: $e');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _confirmDelete(AnalysisRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Palette.white,
        shape: const RoundedRectangleBorder(borderRadius: Radii.card),
        title: const Text('Delete this analysis?'),
        content: Text(
          '${r.proteinName} (${r.id}) and its saved results will be removed. '
          'Downloaded reports stay in your files.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
                backgroundColor: Palette.danger, minimumSize: const Size(0, 44)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busyId = r.id);
    try {
      await ApiService.deleteAnalysis(r.id);
      if (!mounted) return;
      setState(() {
        _records = _records.where((x) => x.id != r.id).toList();
        _busyId = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _busyId = null);
        _toast('Could not delete this analysis: $e');
      }
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final items = _visible;

    return Scaffold(
      appBar: AppBar(title: const Text('Analysis history')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load your history',
                    message: _error!,
                    actionLabel: 'Try again',
                    onAction: _load,
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.s),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: const InputDecoration(
                            hintText: 'Search protein, analysis ID or PDB ID',
                            prefixIcon: Icon(Icons.search_rounded, size: 20),
                          ),
                        ),
                      ),
                      Expanded(
                        child: items.isEmpty
                            ? EmptyState(
                                icon: Icons.history_rounded,
                                title: _records.isEmpty ? 'No analyses yet' : 'Nothing matches',
                                message: _records.isEmpty
                                    ? 'Your completed runs will be listed here with their results.'
                                    : 'Try a different protein name or ID.',
                                actionLabel: _records.isEmpty ? 'Start analysis' : 'Clear search',
                                onAction: () => _records.isEmpty
                                    ? Navigator.pushNamed(context, Routes.newAnalysis)
                                    : setState(() => _query = ''),
                              )
                            : RefreshIndicator(
                                onRefresh: _load,
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                      Insets.m, Insets.xs, Insets.m, Insets.xl),
                                  itemCount: items.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: Insets.s),
                                  itemBuilder: (_, i) {
                                    final r = items[i];
                                    final busy = _busyId == r.id;
                                    return EnzyCard(
                                      onTap: busy ? null : () => _open(r),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                  child: Text(r.proteinName, style: t.titleMedium)),
                                              EnzyTag(
                                                  label: '${r.confidence}% confidence',
                                                  tone: TagTone.yellow),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(r.id, style: t.bodySmall),
                                          const SizedBox(height: Insets.s),
                                          DetailRow(label: 'Run at', value: _stamp(r.createdAt)),
                                          DetailRow(label: 'Input type', value: r.inputType),
                                          DetailRow(label: 'PDB ID', value: r.pdbId),
                                          DetailRow(label: 'Ligand', value: r.ligand),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final m in r.modules)
                                                EnzyTag(label: m, tone: TagTone.lavender),
                                            ],
                                          ),
                                          const SizedBox(height: Insets.s),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: busy ? null : () => _open(r),
                                                  style: OutlinedButton.styleFrom(
                                                      minimumSize: const Size.fromHeight(42)),
                                                  child: busy
                                                      ? const SizedBox(
                                                          width: 18, height: 18,
                                                          child: CircularProgressIndicator(
                                                              strokeWidth: 2))
                                                      : const Text('Open'),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              IconButton(
                                                onPressed: busy ? null : () => _downloadReport(r),
                                                icon: const Icon(Icons.download_rounded),
                                                color: Palette.darkTeal,
                                                tooltip: 'Download report',
                                              ),
                                              IconButton(
                                                onPressed: busy ? null : () => _confirmDelete(r),
                                                icon: const Icon(Icons.delete_outline_rounded),
                                                color: Palette.mutedText,
                                                tooltip: 'Delete analysis',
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
                    ],
                  ),
      ),
    );
  }
}
