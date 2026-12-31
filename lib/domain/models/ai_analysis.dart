/// Structured paper-grounded analysis returned by the AI Research Assistant.
/// Explicitly separates facts extracted from the publication text vs. synthesis.
class PaperAnalysis {
  const PaperAnalysis({
    required this.simpleSummary,
    required this.coreFindings,
    required this.genesAndQtls,
    required this.molecularMarkers,
    required this.methodology,
    required this.populationAndSample,
    required this.statisticalMethods,
    required this.majorResults,
    required this.limitations,
    required this.breedingApplications,
    required this.futureDirections,
    required this.sourceNote,
    required this.isLocalExtractive,
  });

  final String simpleSummary;
  final List<String> coreFindings;
  final List<String> genesAndQtls;
  final List<String> molecularMarkers;
  final String methodology;
  final String populationAndSample;
  final List<String> statisticalMethods;
  final List<String> majorResults;
  final String limitations;
  final String breedingApplications;
  final String futureDirections;
  final String sourceNote;
  final bool isLocalExtractive;
}
