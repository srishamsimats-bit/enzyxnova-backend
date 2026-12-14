import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/auth_service.dart';
import '../core/models.dart';
import '../core/url.dart';
import '../data/mock_analysis.dart' show kModules;

/// Thrown for any Groq failure (network, HTTP, or malformed response) so
/// the Processing screen can show one clean message.
class GroqException implements Exception {
  final String message;
  GroqException(this.message);
  @override
  String toString() => message;
}

/// Calls the backend analysis endpoint and turns its response into the app's
/// own models. Provider credentials remain on the server.
class GroqService {
  static Future<AnalysisResult> analyze({
    required AnalysisInput input,
    required List<String> moduleIds,
    String mutation = '',
  }) async {
    if (moduleIds.isEmpty) {
      throw GroqException('Select at least one analysis module first.');
    }

    final modules = kModules.where((m) => moduleIds.contains(m.id)).toList();

    http.Response res;
    try {
      res = await http
          .post(
            Url.endpoint('/analyze'),
            headers: {
              'Content-Type': 'application/json',
              if (AuthService.token != null)
                'Authorization': 'Bearer ${AuthService.token}',
            },
            body: jsonEncode({
              'messages': [
                {'role': 'system', 'content': _systemPrompt},
                {
                  'role': 'user',
                  'content': _buildPrompt(input, modules, mutation)
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 70));
    } catch (_) {
      throw GroqException(
          'Could not reach the backend. Check your connection and try again.');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw GroqException(
          'The backend returned an unreadable analysis response.');
    }
    if (res.statusCode != 200) {
      throw GroqException(
        (decoded['error'] ?? 'Analysis request failed (${res.statusCode}).')
            .toString(),
      );
    }

    final choices = decoded['choices'] as List?;
    if (choices == null || choices.isEmpty) {
      throw GroqException('Groq returned no choices.');
    }
    final message = (choices.first as Map)['message'] as Map?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw GroqException('Groq returned an empty analysis.');
    }

    Map<String, dynamic> data;
    try {
      data = jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      throw GroqException('Could not parse the analysis Groq returned.');
    }

    return _toAnalysisResult(data, moduleIds);
  }

  static const _systemPrompt =
      'You are the analysis engine behind EnzyXNova, a bioinformatics '
      'platform for enzyme analysis. Given a protein/enzyme input and a '
      'list of requested analysis modules, respond with ONLY a single JSON '
      'object — no prose, no markdown fences — following the schema you '
      'are given exactly. Reason like a computational biochemist: give '
      'scientifically plausible values consistent with the enzyme class '
      'and input you are given. Never claim a value is experimental unless '
      "it plausibly is; otherwise mark it 'computational' or 'mlPredicted' "
      'and give a realistic (not maximal) confidence 0-100. Include an '
      'entry for every requested module id — never omit one.';

  static String _buildPrompt(
    AnalysisInput input,
    List<AnalysisModule> modules,
    String mutation,
  ) {
    final b = StringBuffer()..writeln('INPUT');
    switch (input.kind) {
      case InputKind.sequence:
        b.writeln('Type: protein sequence');
        b.writeln('Sequence: ${input.sequence}');
      case InputKind.structureFile:
        b.writeln('Type: uploaded structure file');
        b.writeln('File name: ${input.structureFileName}');
      case InputKind.pdbId:
        b.writeln('Type: PDB ID');
        b.writeln('PDB ID: ${input.pdbId}');
      case InputKind.ligand:
        b.writeln('Type: ligand only (no protein input)');
    }
    if (input.proteinLabel.trim().isNotEmpty) {
      b.writeln('Protein label given by user: ${input.proteinLabel}');
    }
    if (input.ligandName.trim().isNotEmpty) {
      b.writeln('Ligand name: ${input.ligandName}');
    }
    if (input.ligandSmiles.trim().isNotEmpty) {
      b.writeln('Ligand SMILES: ${input.ligandSmiles}');
    }
    if (modules.any((m) => m.id == 'mutation') && mutation.trim().isNotEmpty) {
      b.writeln('Mutation to evaluate: ${mutation.trim()}');
    }

    b.writeln();
    b.writeln('REQUESTED MODULES');
    for (final m in modules) {
      b.writeln('- ${m.id}: ${m.title} — ${m.subtitle}');
    }

    b.writeln();
    b.writeln('Respond with exactly this JSON shape:');
    b.writeln(_schemaHint);
    return b.toString();
  }

  static const _schemaHint = r'''
{
  "protein": {
    "name": string, "uniprot": string, "pdbId": string, "ecNumber": string,
    "organism": string, "length": number, "chains": number, "ligand": string
  },
  "modules": {
    "<module_id>": {
      "title": string,
      "value": string,
      "unit": string,
      "plainMeaning": string,
      "scientificDetails": { "<label>": "<value>", "...": "..." },
      "evidence": "experimental" | "database" | "computational" | "mlPredicted",
      "confidence": number,
      "sources": [string, "..."],
      "interpretation": string,
      "curve": [number, "..."],
      "table": [["<header 1>", "<header 2>"], ["<row 1 col 1>", "<row 1 col 2>"]]
    }
  }
}
Use the exact module ids given above as the keys under "modules". Use [] for
"curve" or "table" when a module has no trend or table to show.
''';

  static AnalysisResult _toAnalysisResult(
    Map<String, dynamic> data,
    List<String> moduleIds,
  ) {
    final protein = ProteinSummary.fromJson(
        (data['protein'] as Map?)?.cast<String, dynamic>() ?? const {});

    final modulesRaw =
        (data['modules'] as Map?)?.cast<String, dynamic>() ?? const {};
    final results = <String, ModuleResult>{};

    for (final id in moduleIds) {
      final m = (modulesRaw[id] as Map?)?.cast<String, dynamic>();
      if (m == null) continue;
      results[id] = ModuleResult.fromJson(id, m);
    }

    return AnalysisResult(protein: protein, modules: results);
  }
}
