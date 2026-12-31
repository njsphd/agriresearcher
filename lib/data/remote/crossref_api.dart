import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/utils/abstract_reconstructor.dart';
import '../../core/utils/deduplicator.dart';
import '../../domain/models/publication.dart';

class CrossrefApi {
  CrossrefApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Publication?> fetchByDoi(String doi) async {
    final norm = PublicationDeduplicator.normalizeDoi(doi);
    if (norm == null) return null;

    final uri = Uri.parse(
      '${AppConstants.crossrefBaseUrl}/works/${Uri.encodeComponent(norm)}',
    );
    final response = await _client
        .get(uri, headers: const {'User-Agent': AppConstants.userAgent})
        .timeout(AppConstants.requestTimeout);

    if (response.statusCode != 200) return null;
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final message = decoded['message'] as Map<String, dynamic>?;
    if (message == null) return null;

    final titleList = message['title'] as List? ?? const [];
    final title = titleList.isNotEmpty
        ? AbstractReconstructor.stripMarkup(titleList.first.toString())
        : '';
    if (title.isEmpty) return null;

    final authorList = message['author'] as List? ?? const [];
    final authors = <String>[];
    final affiliations = <String>{};
    for (final a in authorList) {
      if (a is! Map) continue;
      final given = a['given']?.toString() ?? '';
      final family = a['family']?.toString() ?? '';
      final full = '$given $family'.trim();
      if (full.isNotEmpty) authors.add(full);
      final affs = a['affiliation'] as List? ?? const [];
      for (final af in affs) {
        if (af is Map && af['name'] != null) {
          affiliations.add(af['name'].toString());
        }
      }
    }

    final journalList = message['container-title'] as List? ?? const [];
    final journal =
        journalList.isNotEmpty ? journalList.first.toString() : 'Crossref';

    final refs = (message['reference'] as List? ?? const [])
        .take(20)
        .whereType<Map>()
        .map((r) =>
            r['unstructured']?.toString() ??
            r['DOI']?.toString() ??
            r['article-title']?.toString() ??
            '')
        .where((s) => s.isNotEmpty)
        .toList();

    final dateParts =
        ((message['issued'] as Map?)?['date-parts'] as List?)?.firstOrNull;
    DateTime? pubDate;
    if (dateParts is List && dateParts.isNotEmpty) {
      final year = (dateParts[0] as num?)?.toInt() ?? 2000;
      final month = dateParts.length > 1 ? (dateParts[1] as num?)?.toInt() ?? 1 : 1;
      final day = dateParts.length > 2 ? (dateParts[2] as num?)?.toInt() ?? 1 : 1;
      pubDate = DateTime(year, month, day);
    }

    return Publication(
      id: PublicationDeduplicator.stableId(doi: norm, title: title),
      title: title,
      authors: authors,
      affiliations: affiliations.toList(),
      journal: journal,
      publishedDate: pubDate,
      doi: norm,
      abstractText:
          AbstractReconstructor.stripMarkup(message['abstract'] as String?),
      citationCount: (message['is-referenced-by-count'] as num?)?.toInt() ?? 0,
      references: refs,
      publisherUrl: message['URL'] as String? ?? 'https://doi.org/$norm',
      source: 'Crossref',
      fetchedAt: DateTime.now(),
    );
  }
}
