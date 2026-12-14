/// Data models for the frontend. Screens read these shapes; GroqService
/// builds them from Groq's response and ApiService builds them from the
/// EnzyXNova backend's responses.

enum InputKind { sequence, structureFile, pdbId, ligand }

class AnalysisInput {
  InputKind kind;
  String sequence;      // FASTA / raw amino acids
  String pdbId;
  String structureFileName;
  String ligandSmiles;
  String ligandName;
  String proteinLabel;

  AnalysisInput({
    this.kind = InputKind.sequence,
    this.sequence = '',
    this.pdbId = '',
    this.structureFileName = '',
    this.ligandSmiles = '',
    this.ligandName = '',
    this.proteinLabel = '',
  });

  bool get hasProteinInput =>
      sequence.trim().isNotEmpty ||
      pdbId.trim().isNotEmpty ||
      structureFileName.isNotEmpty;

  /// Label shown in history/reports — "Protein sequence", "PDB ID", etc.
  String get kindLabel => switch (kind) {
        InputKind.sequence => 'Protein sequence',
        InputKind.structureFile => 'Structure file',
        InputKind.pdbId => 'PDB ID',
        InputKind.ligand => 'Ligand',
      };
}

class ExampleProtein {
  final String name;
  final String enzymeClass;
  final String organism;
  final String pdbId;
  final String ligand;
  final String sequence;
  final String description;
  final List<String> recommended;

  const ExampleProtein({
    required this.name,
    required this.enzymeClass,
    required this.organism,
    required this.pdbId,
    required this.ligand,
    required this.sequence,
    required this.description,
    required this.recommended,
  });
}

/// One selectable analysis module (ΔG, Active Site, …). Static catalog —
/// not user data, so this isn't backed by the API.
class AnalysisModule {
  final String id;
  final String title;
  final String subtitle;
  final String group; // 'Thermodynamics' | 'Catalytic Intelligence'

  const AnalysisModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.group,
  });
}

enum Evidence { experimental, database, computational, mlPredicted }

Evidence evidenceFromString(dynamic v) {
  switch (v?.toString()) {
    case 'experimental':
      return Evidence.experimental;
    case 'database':
      return Evidence.database;
    case 'mlPredicted':
      return Evidence.mlPredicted;
    default:
      return Evidence.computational;
  }
}

/// A completed module result, rendered as a full mini-report.
class ModuleResult {
  final String moduleId;
  final String title;
  final String value;
  final String unit;
  final String plainMeaning;
  final Map<String, String> scientificDetails;
  final Evidence evidence;
  final int confidence; // 0–100
  final List<String> sources;
  final String interpretation;
  final List<double> curve;      // energy landscape / trend, may be empty
  final List<List<String>> table; // header row first, may be empty

  const ModuleResult({
    required this.moduleId,
    required this.title,
    required this.value,
    this.unit = '',
    required this.plainMeaning,
    this.scientificDetails = const {},
    this.evidence = Evidence.computational,
    this.confidence = 0,
    this.sources = const [],
    this.interpretation = '',
    this.curve = const [],
    this.table = const [],
  });

  factory ModuleResult.fromJson(String moduleId, Map<String, dynamic> json) {
    return ModuleResult(
      moduleId: moduleId,
      title: (json['title'] ?? moduleId).toString(),
      value: (json['value'] ?? '—').toString(),
      unit: (json['unit'] ?? '').toString(),
      plainMeaning: (json['plainMeaning'] ?? '').toString(),
      scientificDetails: (json['scientificDetails'] as Map?)
              ?.map((k, v) => MapEntry(k.toString(), v.toString())) ??
          const {},
      evidence: evidenceFromString(json['evidence']),
      confidence: int.tryParse('${json['confidence'] ?? 0}') ?? 0,
      sources: (json['sources'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      interpretation: (json['interpretation'] ?? '').toString(),
      curve: (json['curve'] as List?)
              ?.map((e) => double.tryParse('$e') ?? 0.0)
              .toList() ??
          const [],
      table: (json['table'] as List?)
              ?.map((row) => (row as List).map((c) => c.toString()).toList())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'value': value,
        'unit': unit,
        'plainMeaning': plainMeaning,
        'scientificDetails': scientificDetails,
        'evidence': evidence.name,
        'confidence': confidence,
        'sources': sources,
        'interpretation': interpretation,
        'curve': curve,
        'table': table,
      };
}

class ProteinSummary {
  final String name;
  final String uniprot;
  final String pdbId;
  final String ecNumber;
  final String organism;
  final int length;
  final int chains;
  final String ligand;

  const ProteinSummary({
    required this.name,
    required this.uniprot,
    required this.pdbId,
    required this.ecNumber,
    required this.organism,
    required this.length,
    required this.chains,
    required this.ligand,
  });

  factory ProteinSummary.fromJson(Map<String, dynamic> json) {
    return ProteinSummary(
      name: (json['name'] ?? 'Unidentified protein').toString(),
      uniprot: (json['uniprot'] ?? '').toString(),
      pdbId: (json['pdbId'] ?? '').toString(),
      ecNumber: (json['ecNumber'] ?? '').toString(),
      organism: (json['organism'] ?? '').toString(),
      length: int.tryParse('${json['length'] ?? ''}') ?? 0,
      chains: int.tryParse('${json['chains'] ?? ''}') ?? 1,
      ligand: (json['ligand'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'uniprot': uniprot,
        'pdbId': pdbId,
        'ecNumber': ecNumber,
        'organism': organism,
        'length': length,
        'chains': chains,
        'ligand': ligand,
      };
}

/// One entry in Analysis History — the summary shape the backend's
/// /analyses/<userId> list returns.
class AnalysisRecord {
  final String id; // analysis_code, e.g. ENZ-2026-0184
  final String proteinName;
  final DateTime createdAt;
  final String inputType;
  final String pdbId;
  final String ligand;
  final List<String> modules;
  final int confidence;

  const AnalysisRecord({
    required this.id,
    required this.proteinName,
    required this.createdAt,
    required this.inputType,
    required this.pdbId,
    required this.ligand,
    required this.modules,
    required this.confidence,
  });

  factory AnalysisRecord.fromJson(Map<String, dynamic> json) {
    return AnalysisRecord(
      id: (json['id'] ?? '').toString(),
      proteinName: (json['proteinName'] ?? 'Unidentified protein').toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      inputType: (json['inputType'] ?? '').toString(),
      pdbId: (json['pdbId'] ?? '').toString(),
      ligand: (json['ligand'] ?? '').toString(),
      modules: (json['modules'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      confidence: int.tryParse('${json['confidence'] ?? 0}') ?? 0,
    );
  }
}

class SavedProtein {
  final int id;
  final String name;
  final String pdbId;
  final String organism;
  final String enzymeClass;
  final DateTime savedAt;

  const SavedProtein({
    required this.id,
    required this.name,
    required this.pdbId,
    required this.organism,
    required this.enzymeClass,
    required this.savedAt,
  });

  factory SavedProtein.fromJson(Map<String, dynamic> json) {
    return SavedProtein(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      name: (json['name'] ?? 'Unnamed protein').toString(),
      pdbId: (json['pdbId'] ?? '').toString(),
      organism: (json['organism'] ?? '').toString(),
      enzymeClass: (json['enzymeClass'] ?? '').toString(),
      savedAt: DateTime.tryParse(json['savedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// One completed analysis run: the identified protein plus every requested
/// module's result, keyed by module id. This is what flows from the
/// Processing screen (or a reopened history entry) to the Results screen
/// via route arguments. [code] is the backend's analysis_code once the run
/// has been persisted — null if saving to history failed or hasn't
/// happened yet, which is fine; the results screen still works from
/// [protein] and [modules] alone.
class AnalysisResult {
  final ProteinSummary protein;
  final Map<String, ModuleResult> modules;
  final String? code;

  const AnalysisResult({required this.protein, required this.modules, this.code});

  ModuleResult? module(String id) => modules[id];

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    final resultsRaw = (json['results'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AnalysisResult(
      code: json['id']?.toString(),
      protein: ProteinSummary.fromJson((json['protein'] as Map?)?.cast<String, dynamic>() ?? const {}),
      modules: {
        for (final entry in resultsRaw.entries)
          entry.key: ModuleResult.fromJson(entry.key, (entry.value as Map).cast<String, dynamic>()),
      },
    );
  }
}

class ReportFile {
  final int id;
  final String title;
  final String proteinName;
  final DateTime createdAt;
  final String format; // PDF / CSV / JSON
  final String size;
  final String? analysisCode;

  const ReportFile({
    required this.id,
    required this.title,
    required this.proteinName,
    required this.createdAt,
    required this.format,
    required this.size,
    this.analysisCode,
  });

  factory ReportFile.fromJson(Map<String, dynamic> json) {
    return ReportFile(
      id: int.tryParse('${json['id'] ?? 0}') ?? 0,
      title: (json['title'] ?? 'Report').toString(),
      proteinName: (json['proteinName'] ?? '').toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      format: (json['format'] ?? 'PDF').toString(),
      size: (json['size'] ?? '').toString(),
      analysisCode: json['analysisCode']?.toString(),
    );
  }
}
