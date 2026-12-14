import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../services/pdf_report_service.dart';
import '../widgets/common.dart';

/// Reports — generated files the user can re-download or delete.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _loading = true;
  String? _error;
  List<ReportFile> _files = const [];
  int? _busyId;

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
      final files = await ApiService.listReports();
      if (!mounted) return;
      setState(() {
        _files = files;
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

  (Color, IconData) _style(String format) => switch (format) {
        'PDF' => (Palette.danger, Icons.picture_as_pdf_outlined),
        'CSV' => (Palette.success, Icons.table_chart_outlined),
        _ => (Palette.darkTeal, Icons.data_object_rounded),
      };

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _download(ReportFile f) async {
    if (f.analysisCode == null || f.analysisCode!.isEmpty) {
      _toast('This report has no linked analysis to regenerate from.');
      return;
    }
    setState(() => _busyId = f.id);
    try {
      final result = await ApiService.analysisDetail(f.analysisCode!);
      await PdfReportService.generateAndShare(protein: result.protein, modules: result.modules);
    } catch (e) {
      _toast('Could not regenerate this report: $e');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(ReportFile f) async {
    setState(() => _busyId = f.id);
    try {
      await ApiService.deleteReport(f.id);
      if (!mounted) return;
      setState(() {
        _files = _files.where((x) => x.id != f.id).toList();
        _busyId = null;
      });
      _toast('Deleted "${f.title}"');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyId = null);
      _toast('Could not delete this report: $e');
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load your reports',
                    message: _error!,
                    actionLabel: 'Try again',
                    onAction: _load,
                  )
                : _files.isEmpty
                    ? EmptyState(
                        icon: Icons.description_outlined,
                        title: 'No reports yet',
                        message: 'Run an analysis and generate a report to see it here.',
                        actionLabel: 'Start analysis',
                        onAction: () => Navigator.pushNamed(context, Routes.newAnalysis),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
                          itemCount: _files.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: Insets.s),
                          itemBuilder: (_, i) {
                            if (i == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: Insets.xs),
                                child: Text('${_files.length} reports generated',
                                    style: t.bodySmall),
                              );
                            }
                            final f = _files[i - 1];
                            final (color, icon) = _style(f.format);
                            final busy = _busyId == f.id;

                            return EnzyCard(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(icon, size: 19, color: color),
                                  ),
                                  const SizedBox(width: Insets.s),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(f.title, style: t.titleMedium),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${f.format} · ${f.size} · ${_date(f.createdAt)}',
                                          style: t.bodySmall,
                                        ),
                                        const SizedBox(height: Insets.s),
                                        Row(
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: busy ? null : () => _download(f),
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 40),
                                                padding:
                                                    const EdgeInsets.symmetric(horizontal: 14),
                                              ),
                                              icon: busy
                                                  ? const SizedBox(
                                                      width: 15, height: 15,
                                                      child:
                                                          CircularProgressIndicator(strokeWidth: 2))
                                                  : const Icon(Icons.download_rounded, size: 17),
                                              label: const Text('Download'),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              onPressed: busy ? null : () => _delete(f),
                                              icon: const Icon(Icons.delete_outline_rounded),
                                              color: Palette.mutedText,
                                              tooltip: 'Delete report',
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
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
