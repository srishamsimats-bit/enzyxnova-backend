import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/models.dart';

/// Builds an actual PDF from a live (or reopened) analysis and hands it to
/// the OS share/print sheet via `printing` — the user can save, print or
/// share it from there, no manual file/storage handling needed.
class PdfReportService {
  static Future<Uint8List> generateAndShare({
    required ProteinSummary protein,
    required Map<String, ModuleResult> modules,
  }) async {
    // Base14 PDF fonts (Helvetica) can't draw Δ, —, − — all over ΔG/ΔH/ΔS
    // output — so load a Unicode-capable font. `printing` fetches and
    // caches this automatically; no asset bundling needed.
    final base = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final italic = await PdfGoogleFonts.notoSansItalic();

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: base, bold: bold, italic: italic),
    );
    final name = protein.name.trim().isEmpty ? 'Unidentified protein' : protein.name;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text('EnzyXNova — Analysis Report',
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
          pw.SizedBox(height: 16),
          _proteinSection(protein, name),
          pw.SizedBox(height: 18),
          for (final m in modules.values) ...[
            _moduleSection(m),
            pw.SizedBox(height: 16),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.layoutPdf(
      onLayout: (_) => bytes,
      name: '${name}_report.pdf',
    );
    return bytes;
  }

  /// Human-readable size for the reports list — "180 KB", "1.2 MB".
  static String formatSize(Uint8List bytes) {
    final kb = bytes.length / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  static pw.Widget _proteinSection(ProteinSummary p, String name) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.teal200),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          _row('UniProt ID', p.uniprot),
          _row('PDB ID', p.pdbId),
          _row('EC number', p.ecNumber),
          _row('Organism', p.organism),
          _row('Sequence length', p.length > 0 ? '${p.length} residues' : ''),
          _row('Chains', p.chains > 0 ? '${p.chains}' : ''),
          _row('Ligand', p.ligand),
        ],
      ),
    );
  }

  static pw.Widget _moduleSection(ModuleResult m) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(m.title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text('${m.value} ${m.unit}'.trim(),
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.teal700)),
        if (m.plainMeaning.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          pw.Text(m.plainMeaning, style: const pw.TextStyle(fontSize: 10.5)),
        ],
        if (m.scientificDetails.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          for (final e in m.scientificDetails.entries) _row(e.key, e.value),
        ],
        if (m.table.length > 1) ...[
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headers: m.table.first,
            data: m.table.skip(1).toList(),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          ),
        ],
        if (m.interpretation.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text('Interpretation: ${m.interpretation}',
              style: pw.TextStyle(fontSize: 9.5, fontStyle: pw.FontStyle.italic)),
        ],
        pw.SizedBox(height: 4),
        pw.Text(
          'Confidence: ${m.confidence}%   ·   Evidence: ${m.evidence.name}'
          '${m.sources.isNotEmpty ? '   ·   Sources: ${m.sources.join(', ')}' : ''}',
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
        ),
        pw.Divider(color: PdfColors.grey300, height: 16),
      ],
    );
  }

  static pw.Widget _row(String label, String value) {
    if (value.trim().isEmpty) return pw.SizedBox();
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(label, style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700)),
          ),
          pw.Expanded(child: pw.Text(value, style: const pw.TextStyle(fontSize: 9.5))),
        ],
      ),
    );
  }
}
