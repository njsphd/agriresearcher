class AppConstants {
  AppConstants._();

  static const String appName = 'AgriResearcher';
  static const String appTagline = 'Scientific Research Discovery Platform';
  static const String appVersion = '1.1.1';
  static const String creatorAttribution = 'Created by N. Jagadeeshselvam';

  // Scientific API base URLs
  static const String openAlexBaseUrl = 'https://api.openalex.org';
  static const String europePmcBaseUrl =
      'https://www.ebi.ac.uk/europepmc/webservices/rest';
  static const String crossrefBaseUrl = 'https://api.crossref.org';
  static const String pubmedBaseUrl =
      'https://eutils.ncbi.nlm.nih.gov/entrez/eutils';

  // Polite-pool identification headers (per API guidelines; no secrets)
  static const String userAgent =
      'AgriResearcher/1.0 (https://agriresearcher.app; contact: support@agriresearcher.app)';
  static const String openAlexMailto = 'support@agriresearcher.app';

  // Pagination & caching
  static const int defaultPageSize = 20;
  static const Duration cacheMaxAge = Duration(hours: 6);
  static const Duration requestTimeout = Duration(seconds: 15);
}
