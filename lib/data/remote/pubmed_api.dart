import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/utils/deduplicator.dart';
import '../../domain/models/publication.dart';

class PubMedApi {
  PubMedApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Publication>> search({
    required String query,
    int maxResults = 10,
  }) async {
    final searchUri =
        Uri.parse('${AppConstants.pubmedBaseUrl}/esearch.fcgi').replace(
      queryParameters: {
        'db': 'pubmed',
        'term': query,
        'retmode': 'json',
        'retmax': maxResults.toString(),
        'sort': 'pub date',
      },
    );

    final searchRes = await _client
        .get(searchUri, headers: const {'Accept': 'application/json'})
        .timeout(AppConstants.requestTimeout);
    if (searchRes.statusCode != 200) return const [];

    final searchJson = jsonDecode(searchRes.body) as Map<String, dynamic>;
    final idList =
        (searchJson['esearchresult'] as Map<String, dynamic>?)?['idlist']
                as List? ??
            const [];
    if (idList.isEmpty) return const [];

    final summaryUri =
        Uri.parse('${AppConstants.pubmedBaseUrl}/esummary.fcgi').replace(
      queryParameters: {
        'db': 'pubmed',
        'id': idList.join(','),
        'retmode': 'json',
      },
    );
    final summaryRes = await _client
        .get(summaryUri, headers: const {'Accept': 'application/json'})
        .timeout(AppConstants.requestTimeout);
    if (summaryRes.statusCode != 200) return const [];

    final summaryJson = jsonDecode(summaryRes.body) as Map<String, dynamic>;
    final resultMap = summaryJson['result'] as Map<String, dynamic>? ?? const {};

    final publications = <Publication>[];
    for (final rawId in idList) {
      final pmid = rawId.toString();
      final item = resultMap[pmid];
      if (item is! Map<String, dynamic>) continue;

      final title = (item['title'] as String? ?? '').trim();
      if (title.isEmpty) continue;

      final authors = (item['authors'] as List? ?? const [])
          .whereType<Map>()
          .map((a) => a['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();

      String? doi;
      for (final aid in (item['articleids'] as List? ?? const [])) {
        if (aid is Map && aid['idtype'] == 'doi') {
          doi = PublicationDeduplicator.normalizeDoi(aid['value']?.toString());
          break;
        }
      }

      final journal = item['fulljournalname'] as String? ??
          item['source'] as String? ??
          'PubMed';

      publications.add(
        Publication(
          id: PublicationDeduplicator.stableId(
            doi: doi,
            pmid: pmid,
            title: title,
          ),
          title: title,
          authors: authors,
          journal: journal,
          doi: doi,
          pmid: pmid,
          abstractText: '',
          publisherUrl: 'https://pubmed.ncbi.nlm.nih.gov/$pmid/',
          source: 'PubMed',
          fetchedAt: DateTime.now(),
        ),
      );
    }
    return publications;
  }
}
