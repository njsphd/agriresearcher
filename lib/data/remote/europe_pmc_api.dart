import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/utils/abstract_reconstructor.dart';
import '../../core/utils/deduplicator.dart';
import '../../domain/models/publication.dart';

class EuropePmcApi {
  EuropePmcApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Publication>> search({
    required String query,
    List<String>? titleAbsTerms,
    String? journalIssn,
    int? yearFrom,
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
    String sort = 'P_PDATE_D desc', // newest first
    bool openAccessOnly = false,
  }) async {
    final trimmed = query.trim();
    final topicExpr = (titleAbsTerms != null && titleAbsTerms.isNotEmpty)
        ? titleAbsTerms
            .map((t) => 'TITLE_ABS:"${t.replaceAll('"', '').trim()}"')
            .join(' OR ')
        : trimmed;
    final parts = <String>[
      if (journalIssn != null && journalIssn.trim().isNotEmpty)
        'ISSN:"${journalIssn.trim()}"',
      if (topicExpr.isNotEmpty) '($topicExpr)',
      if (yearFrom != null)
        'FIRST_PDATE:[$yearFrom-01-01 TO ${DateTime.now().year + 1}-12-31]',
      if (openAccessOnly) 'OPEN_ACCESS:Y',
    ];
    final fullQuery = parts.join(' AND ');
    if (fullQuery.isEmpty) return const [];

    final uri = Uri.parse('${AppConstants.europePmcBaseUrl}/search').replace(
      queryParameters: {
        'query': fullQuery,
        'format': 'json',
        'resultType': 'core',
        'pageSize': pageSize.toString(),
        'page': page.toString(),
        'sort': sort,
      },
    );

    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(AppConstants.requestTimeout);

    if (response.statusCode == 429) {
      throw Exception('Europe PMC rate limit reached. Please retry shortly.');
    }
    if (response.statusCode != 200) {
      throw Exception('Europe PMC returned HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final resultList = (json['resultList'] as Map<String, dynamic>?)?['result']
            as List? ??
        const [];

    return resultList
        .whereType<Map<String, dynamic>>()
        .map(_parseResult)
        .where((p) => p.title.isNotEmpty)
        .toList();
  }

  Publication _parseResult(Map<String, dynamic> r) {
    final title = AbstractReconstructor.stripMarkup(r['title'] as String?);
    final doi = PublicationDeduplicator.normalizeDoi(r['doi'] as String?);
    final pmid = r['pmid'] as String?;
    final pmcid = r['pmcid'] as String?;
    final authorString = r['authorString'] as String? ?? '';
    final authors = authorString
        .split(',')
        .map((s) => s.trim().replaceAll(RegExp(r'\.$'), ''))
        .where((s) => s.isNotEmpty)
        .toList();

    final journalInfo = r['journalInfo'] as Map<String, dynamic>?;
    final journalObj = journalInfo?['journal'] as Map<String, dynamic>?;
    final journal = journalObj?['title'] as String? ??
        r['journalTitle'] as String? ??
        'Europe PMC';

    final pubDateStr = r['firstPublicationDate'] as String?;
    final publishedDate =
        pubDateStr != null ? DateTime.tryParse(pubDateStr) : null;

    final abstractText =
        AbstractReconstructor.stripMarkup(r['abstractText'] as String?);

    final isOa = (r['isOpenAccess'] as String?)?.toUpperCase() == 'Y';
    String? pdfUrl;
    String? publisherUrl;
    final fullTextUrls =
        (r['fullTextUrlList'] as Map<String, dynamic>?)?['fullTextUrl']
                as List? ??
            const [];
    for (final entry in fullTextUrls) {
      if (entry is! Map) continue;
      final style = entry['documentStyle']?.toString().toLowerCase() ?? '';
      final url = entry['url']?.toString();
      if (url == null || url.isEmpty) continue;
      if (style == 'pdf' && pdfUrl == null) {
        pdfUrl = url;
      } else if (publisherUrl == null) {
        publisherUrl = url;
      }
    }
    publisherUrl ??= doi != null
        ? 'https://doi.org/$doi'
        : (pmcid != null
            ? 'https://europepmc.org/article/PMC/$pmcid'
            : (pmid != null ? 'https://europepmc.org/article/MED/$pmid' : null));

    final kwList = (r['keywordList'] as Map<String, dynamic>?)?['keyword']
            as List? ??
        const [];
    final keywords = kwList.map((e) => e.toString()).take(8).toList();

    final pubTypeList =
        (r['pubTypeList'] as Map<String, dynamic>?)?['pubType'] as List? ??
            const [];
    final publicationType = pubTypeList.isNotEmpty
        ? pubTypeList.first.toString()
        : 'Journal Article';

    return Publication(
      id: PublicationDeduplicator.stableId(
        doi: doi,
        pmid: pmid,
        externalId: pmcid ?? r['id']?.toString(),
        title: title,
      ),
      title: title,
      authors: authors,
      journal: journal,
      publishedDate: publishedDate,
      doi: doi,
      pmid: pmid,
      pmcid: pmcid,
      externalId: pmcid ?? r['id']?.toString(),
      abstractText: abstractText,
      category: 'Life & Agricultural Sciences',
      publicationType: publicationType,
      isOpenAccess: isOa,
      citationCount: (r['citedByCount'] as num?)?.toInt() ?? 0,
      keywords: keywords,
      publisherUrl: publisherUrl,
      pdfUrl: pdfUrl,
      source: 'Europe PMC',
      fetchedAt: DateTime.now(),
    );
  }
}
