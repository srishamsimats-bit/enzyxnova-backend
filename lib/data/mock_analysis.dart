import '../core/models.dart';

/// The fixed catalog of analysis modules shown on the Analysis Selection
/// screen (ΔG, Active Site, …). This is reference data describing what the
/// app can run, not a result — actual results now come from GroqService
/// (live) or ApiService (reopened from history). No other mock data lives
/// here any more.
const kModules = <AnalysisModule>[
  AnalysisModule(
      id: 'dg',
      title: 'ΔG',
      subtitle: 'Gibbs free energy of the reaction',
      group: 'Thermodynamics'),
  AnalysisModule(
      id: 'dh',
      title: 'ΔH',
      subtitle: 'Enthalpy change and heat balance',
      group: 'Thermodynamics'),
  AnalysisModule(
      id: 'ds',
      title: 'ΔS',
      subtitle: 'Entropy change across the transition',
      group: 'Thermodynamics'),
  AnalysisModule(
      id: 'stability',
      title: 'Stability',
      subtitle: 'Composite stability score out of 100',
      group: 'Thermodynamics'),
  AnalysisModule(
      id: 'landscape',
      title: 'Energy Landscape',
      subtitle: 'Conformational states and minima',
      group: 'Thermodynamics'),
  AnalysisModule(
      id: 'active_site',
      title: 'Active Site',
      subtitle: 'Residues forming the catalytic centre',
      group: 'Catalytic Intelligence'),
  AnalysisModule(
      id: 'catalytic_residues',
      title: 'Catalytic Residues',
      subtitle: 'Curated and predicted residue roles',
      group: 'Catalytic Intelligence'),
  AnalysisModule(
      id: 'pocket',
      title: 'Pocket Mapping',
      subtitle: 'Binding pockets, volume and score',
      group: 'Catalytic Intelligence'),
  AnalysisModule(
      id: 'binding',
      title: 'Binding Affinity',
      subtitle: 'Ligand affinity and ΔG of binding',
      group: 'Catalytic Intelligence'),
  AnalysisModule(
      id: 'mutation',
      title: 'Mutation Impact',
      subtitle: 'Effect of a point mutation such as A123V',
      group: 'Catalytic Intelligence'),
];
