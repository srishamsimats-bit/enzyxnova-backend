import 'dart:async';

import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../data/mock_analysis.dart';
import '../services/api_service.dart';
import '../services/groq_service.dart';
import '../widgets/common.dart';
import '../widgets/molecule_art.dart';

/// Processing — shows which stage is running while Groq analyses the
/// input, then hands the live [AnalysisResult] to the Results screen.
class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  int _stage = 0;
  bool _started = false;
  bool _failed = false;
  String _error = '';
  List<String> _stages = const [];
  Timer? _ticker;

  late AnalysisInput _input;
  late List<String> _moduleIds;
  late String _mutation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final args = ModalRoute
        .of(context)
        ?.settings
        .arguments as Map<String, dynamic>?;
    _input = (args?['input'] as AnalysisInput?) ?? AnalysisInput();
    _moduleIds = (args?['modules'] as List?)?.cast<String>() ?? const [];
    _mutation = (args?['mutation'] as String?) ?? '';

    final moduleNames = kModules
        .where((m) => _moduleIds.contains(m.id))
        .map((m) => 'Running ${m.title}')
        .toList();

    _stages = [
      'Validating input',
      'Identifying the enzyme',
      'Retrieving reference data',
      ...moduleNames,
      'Assembling the report',
    ];

    _run();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Groq answers in one shot, so there is no real per-stage progress to
  /// read. This ticks the stage list forward on a timer purely so the
  /// screen feels alive, and stops one stage short of the end until the
  /// actual response comes back.
  void _startTicker() {
    _ticker = Timer.periodic(const Duration(milliseconds: 650), (t) {
      if (!mounted) return;
      if (_stage >= _stages.length - 1) {
        t.cancel();
        return;
      }
      setState(() => _stage++);
    });
  }

  Future<void> _run() async {
    setState(() {
      _failed = false;
      _error = '';
      _stage = 0;
    });
    _startTicker();

    try {
      final result = await GroqService.analyze(
        input: _input,
        moduleIds: _moduleIds,
        mutation: _mutation,
      );
      _ticker?.cancel();
      if (!mounted) return;
      setState(() => _stage = _stages.length);

      // Persist to history — best-effort. If it fails (offline, backend
      // down), the person still sees their results; it just won't show up
      // in Analysis History afterwards.
      final code = await ApiService.saveAnalysis(
        protein: result.protein,
        modules: result.modules,
        inputType: _input.kindLabel,
      );
      final saved = AnalysisResult(
          protein: result.protein, modules: result.modules, code: code);

      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, Routes.results, arguments: saved);
    } catch (e) {
      _ticker?.cancel();
      if (!mounted) return;
      setState(() {
        _failed = true;
        _error = e is GroqException
            ? e.message
            : 'Something went wrong while analysing this input.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme
        .of(context)
        .textTheme;
    final progress = _stages.isEmpty ? 0.0 : _stage / _stages.length;
    final current = _stage < _stages.length ? _stages[_stage] : 'Finishing up';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Insets.m),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Cancel run'),
                ),
              ),
              const SizedBox(height: Insets.l),
              const HelixArt(height: 200),
              const SizedBox(height: Insets.l),

              if (_failed) ...[
                Icon(Icons.error_outline_rounded, size: 40,
                    color: Palette.danger),
                const SizedBox(height: Insets.s),
                Text('Analysis failed', style: t.headlineSmall),
                const SizedBox(height: 6),
                Text(_error, textAlign: TextAlign.center, style: t.bodySmall),
                const SizedBox(height: Insets.l),
                FilledButton(onPressed: _run, child: const Text('Try again')),
                const SizedBox(height: Insets.s),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to analysis selection'),
                ),
              ] else
                ...[
                  Text('Analysing your enzyme', style: t.headlineSmall),
                  const SizedBox(height: 6),
                  Text(current, style: t.bodySmall),
                  const SizedBox(height: Insets.l),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Palette.line,
                      valueColor: const AlwaysStoppedAnimation(Palette.teal),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('${(progress * 100).round()}% complete',
                      style: t.bodySmall),
                ],

              const SizedBox(height: Insets.l),
              EnzyCard(
                background: Palette.softLavender,
                borderColor: Palette.lavender,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _stages.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Icon(
                              i < _stage
                                  ? Icons.check_circle_rounded
                                  : i == _stage
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.circle_outlined,
                              size: 16,
                              color: i <= _stage ? Palette.darkTeal : Palette
                                  .mutedText,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                _stages[i],
                                style: TextStyle(
                                  fontSize: 13.4,
                                  fontWeight:
                                  i == _stage ? FontWeight.w700 : FontWeight
                                      .w500,
                                  color: i <= _stage
                                      ? Palette.darkText
                                      : Palette.mutedText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
