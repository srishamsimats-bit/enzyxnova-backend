import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// New Analysis — protein sequence or PDB ID input.
class NewAnalysisScreen extends StatefulWidget {
  const NewAnalysisScreen({super.key});

  @override
  State<NewAnalysisScreen> createState() => _NewAnalysisScreenState();
}

class _NewAnalysisScreenState extends State<NewAnalysisScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  final _sequence = TextEditingController();
  final _pdbId = TextEditingController();

  String? _sequenceError;
  String? _pdbError;

  static const _validAminoAcids = 'ACDEFGHIKLMNPQRSTVWYBXZ';

  @override
  void dispose() {
    _tabs.dispose();
    _sequence.dispose();
    _pdbId.dispose();
    super.dispose();
  }

  String _cleanSequence(String raw) => raw
      .split('\n')
      .where((l) => !l.trimLeft().startsWith('>'))
      .join()
      .replaceAll(RegExp(r'[\s\d]'), '')
      .toUpperCase();

  /// Validates amino acid alphabet, length and FASTA shape.
  String? _validateSequence() {
    final raw = _sequence.text.trim();

    if (raw.isEmpty) {
      return 'Paste a sequence or switch to another input';
    }

    final residues = _cleanSequence(raw);

    if (residues.length < 20) {
      return 'Sequence is ${residues.length} residues — at least 20 are needed';
    }

    final bad =
        residues.split('').where((c) => !_validAminoAcids.contains(c)).toSet();

    if (bad.isNotEmpty) {
      return 'Not valid amino acids: ${bad.take(6).join(', ')}';
    }

    return null;
  }

  String? _validatePdbId() {
    final id = _pdbId.text.trim().toUpperCase();

    if (id.isEmpty) {
      return 'Enter a four-character PDB ID such as 1LYZ';
    }

    if (!RegExp(r'^[0-9][A-Z0-9]{3}$').hasMatch(id)) {
      return 'A PDB ID is four characters and starts with a digit';
    }

    return null;
  }

  void _continue() {
    setState(() {
      _sequenceError = null;
      _pdbError = null;
    });

    // Keep ligandSmiles empty for compatibility with the existing model.
    final input = AnalysisInput(ligandSmiles: '');

    if (_tabs.index == 0) {
      final err = _validateSequence();

      if (err != null) {
        setState(() => _sequenceError = err);
        return;
      }

      input
        ..kind = InputKind.sequence
        ..sequence = _sequence.text.trim();
    } else {
      final err = _validatePdbId();

      if (err != null) {
        setState(() => _pdbError = err);
        return;
      }

      input
        ..kind = InputKind.pdbId
        ..pdbId = _pdbId.text.trim().toUpperCase();
    }

    Navigator.pushNamed(
      context,
      Routes.analysisSelection,
      arguments: input,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Start your analysis'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Palette.darkTeal,
          unselectedLabelColor: Palette.mutedText,
          indicatorColor: Palette.teal,
          indicatorWeight: 3,
          dividerColor: Palette.line,
          labelStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          onTap: (_) => setState(() {}),
          tabs: const [
            Tab(text: 'Protein sequence'),
            Tab(text: 'PDB ID'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          children: [
            _sequenceTab(t),
            _pdbTab(t),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          Insets.m,
          Insets.s,
          Insets.m,
          MediaQuery.of(context).padding.bottom + Insets.s,
        ),
        decoration: const BoxDecoration(
          color: Palette.white,
          border: Border(top: BorderSide(color: Palette.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: _continue,
              child: const Text('Choose analysis'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, Routes.exampleLibrary),
              icon: const Icon(Icons.auto_awesome_outlined, size: 17),
              label: const Text('Use an example instead'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wrap(List<Widget> children) => ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.m,
          Insets.m,
          Insets.m,
          Insets.xl,
        ),
        children: children,
      );

  Widget _sequenceTab(TextTheme t) {
    final residues = _cleanSequence(_sequence.text);

    return _wrap([
      Text('Paste FASTA or raw amino acids', style: t.titleMedium),
      const SizedBox(height: 6),
      Text(
        'Header lines starting with ">" are ignored during validation.',
        style: t.bodySmall,
      ),
      const SizedBox(height: Insets.s),
      TextField(
        controller: _sequence,
        maxLines: 10,
        minLines: 7,
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.5,
          letterSpacing: 0.4,
        ),
        onChanged: (_) => setState(() => _sequenceError = null),
        decoration: InputDecoration(
          hintText: '>Example_Enzyme\nMKKIGMFVLGCFLLA...',
          errorText: _sequenceError,
        ),
      ),
      const SizedBox(height: Insets.s),
      Row(
        children: [
          EnzyTag(
            label: '${residues.length} residues',
            tone: residues.isEmpty ? TagTone.neutral : TagTone.teal,
          ),
          const SizedBox(width: 8),
          if (residues.isNotEmpty && _validateSequence() == null)
            const EnzyTag(
              label: 'Valid alphabet',
              tone: TagTone.success,
              icon: Icons.check_rounded,
            ),
        ],
      ),
    ]);
  }

  Widget _pdbTab(TextTheme t) {
    return _wrap([
      Text('Fetch a structure by PDB ID', style: t.titleMedium),
      const SizedBox(height: 6),
      Text(
        'The structure is retrieved from RCSB PDB.',
        style: t.bodySmall,
      ),
      const SizedBox(height: Insets.s),
      TextField(
        controller: _pdbId,
        textCapitalization: TextCapitalization.characters,
        maxLength: 4,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 3,
        ),
        onChanged: (_) => setState(() => _pdbError = null),
        decoration: InputDecoration(
          hintText: '1LYZ',
          counterText: '',
          errorText: _pdbError,
        ),
      ),
      const SizedBox(height: Insets.s),
      Text('Try one of these', style: t.bodySmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final id in ['1LYZ', '4EY7', '3KS3', '1CF3', '1GYC'])
            ActionChip(
              label: Text(id),
              onPressed: () => setState(() {
                _pdbId.text = id;
                _pdbError = null;
              }),
            ),
        ],
      ),
    ]);
  }
}
