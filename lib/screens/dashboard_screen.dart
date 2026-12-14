import 'package:flutter/material.dart';
import '../core/auth_service.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// User Dashboard — the hub every other logged-in screen hangs off.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;
  String? _openingCode;

  int _analysesCount = 0;
  int _savedCount = 0;
  int _reportsCount = 0;
  List<AnalysisRecord> _recent = const [];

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
      final data = await ApiService.dashboard();
      final stats = (data['stats'] as Map).cast<String, dynamic>();
      final recent = (data['recentAnalyses'] as List)
          .map((e) => AnalysisRecord.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
      if (!mounted) return;
      setState(() {
        _analysesCount = int.tryParse('${stats['analysesCount'] ?? 0}') ?? 0;
        _savedCount = int.tryParse('${stats['savedProteinsCount'] ?? 0}') ?? 0;
        _reportsCount = int.tryParse('${stats['reportsCount'] ?? 0}') ?? 0;
        _recent = recent;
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

  Future<void> _openAnalysis(AnalysisRecord r) async {
    setState(() => _openingCode = r.id);
    try {
      final result = await ApiService.analysisDetail(r.id);
      if (!mounted) return;
      Navigator.pushNamed(context, Routes.results, arguments: result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not open this analysis: $e')));
      }
    } finally {
      if (mounted) setState(() => _openingCode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const EnzyLogo(size: 18),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, Routes.settings),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, Routes.profile),
            icon: const Icon(Icons.person_outline_rounded),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load your dashboard',
                    message: _error!,
                    actionLabel: 'Try again',
                    onAction: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.xl),
                      children: [
                        Text('Hello, ${AuthService.name ?? 'there'}', style: t.displaySmall),
                        const SizedBox(height: 6),
                        Text(
                          '$_analysesCount analyses run · $_savedCount proteins saved',
                          style: t.bodySmall,
                        ),
                        const SizedBox(height: Insets.l),

                        // Primary action gets the weight.
                        EnzyCard(
                          background: const Color(0xFFEAF7F6),
                          borderColor: const Color(0xFFCCE9E7),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: Palette.teal,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.biotech_outlined,
                                        color: Colors.white, size: 20),
                                  ),
                                  const SizedBox(width: Insets.s),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('New analysis', style: t.titleMedium),
                                        Text('Sequence, structure, PDB ID or ligand',
                                            style: t.bodySmall),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Insets.m),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pushNamed(context, Routes.newAnalysis),
                                child: const Text('Start analysis'),
                              ),
                              const SizedBox(height: Insets.s),
                              OutlinedButton(
                                onPressed: () =>
                                    Navigator.pushNamed(context, Routes.exampleLibrary),
                                child: const Text('Browse example library'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Insets.m),

                        SectionHeader(
                          title: 'Recent analyses',
                          trailing: TextButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, Routes.analysisHistory),
                            child: const Text('See all'),
                          ),
                        ),
                        const SizedBox(height: Insets.s),
                        if (_recent.isEmpty)
                          EnzyCard(
                            child: Text(
                              'Nothing yet — run your first analysis to see it here.',
                              style: t.bodySmall,
                            ),
                          )
                        else
                          for (final r in _recent)
                            Padding(
                              padding: const EdgeInsets.only(bottom: Insets.s),
                              child: EnzyCard(
                                onTap: _openingCode == r.id ? null : () => _openAnalysis(r),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.proteinName, style: t.titleMedium),
                                          const SizedBox(height: 3),
                                          Text('${r.id} · ${r.inputType} · PDB ${r.pdbId}',
                                              style: t.bodySmall),
                                          const SizedBox(height: 9),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final m in r.modules.take(3))
                                                EnzyTag(label: m, tone: TagTone.lavender),
                                              if (r.modules.length > 3)
                                                EnzyTag(
                                                    label: '+${r.modules.length - 3}',
                                                    tone: TagTone.neutral),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_openingCode == r.id)
                                      const SizedBox(
                                        width: 18, height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    else
                                      const Icon(Icons.chevron_right_rounded,
                                          color: Palette.mutedText),
                                  ],
                                ),
                              ),
                            ),
                        const SizedBox(height: Insets.s),

                        Text('Your library', style: t.headlineSmall),
                        const SizedBox(height: Insets.s),
                        _NavTile(
                          icon: Icons.description_outlined,
                          title: 'Reports',
                          subtitle: '$_reportsCount generated reports',
                          route: Routes.reports,
                        ),
                        _NavTile(
                          icon: Icons.history_rounded,
                          title: 'Analysis history',
                          subtitle: 'Open, download or delete past runs',
                          route: Routes.analysisHistory,
                        ),
                        _NavTile(
                          icon: Icons.bookmark_outline_rounded,
                          title: 'Saved proteins',
                          subtitle: '$_savedCount proteins ready to re-run',
                          route: Routes.savedProteins,
                        ),
                        _NavTile(
                          icon: Icons.person_outline_rounded,
                          title: 'Profile',
                          subtitle: 'Account and research details',
                          route: Routes.profile,
                        ),
                        _NavTile(
                          icon: Icons.settings_outlined,
                          title: 'Settings',
                          subtitle: 'Units, defaults and data preferences',
                          route: Routes.settings,
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.s),
      child: EnzyCard(
        padding: const EdgeInsets.symmetric(horizontal: Insets.m, vertical: 14),
        onTap: () => Navigator.pushNamed(context, route),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Palette.softLavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: Palette.darkTeal),
            ),
            const SizedBox(width: Insets.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14.8, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Palette.mutedText),
          ],
        ),
      ),
    );
  }
}
