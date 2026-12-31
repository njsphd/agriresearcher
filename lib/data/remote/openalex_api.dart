import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/utils/abstract_reconstructor.dart';
import '../../core/utils/deduplicator.dart';
import '../../domain/models/publication.dart';
import '../../domain/repositories/publication_repository.dart';

class OpenAlexApi {
  OpenAlexApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _headers => const {
    'Accept': 'application/json',
    'User-Agent': AppConstants.userAgent,
  };

  Future<List<Publication>> fetchWorks({
    String? search,
    SearchFilters filters = const SearchFilters(),
    String sort = 'publication_date:desc',
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    final filterParts = <String>[];
    if (filters.openAccessOnly) {
      filterParts.add('open_access.is_oa:true');
    }
    if (filters.yearFrom != null && filters.yearTo != null) {
      filterParts.add('publication_year:${filters.yearFrom}-${filters.yearTo}');
    } else if (filters.yearFrom != null) {
      filterParts.add('publication_year:>=${filters.yearFrom}');
    } else if (filters.yearTo != null) {
      filterParts.add('publication_year:<=${filters.yearTo}');
    }
    if (filters.publicationType != null &&
        filters.publicationType!.isNotEmpty) {
      filterParts.add('type:${filters.publicationType!.toLowerCase()}');
    }
    final hasIssn =
        filters.journalIssn != null && filters.journalIssn!.trim().isNotEmpty;
    if (hasIssn) {
      filterParts.add('primary_location.source.issn:${filters.journalIssn!.trim()}');
    }

    final queryParams = <String, String>{
      'page': page.toString(),
      'per-page': pageSize.toString(),
      'sort': sort,
      'mailto': AppConstants.openAlexMailto,
    };

    final effectiveSearch = [
      if (search != null && search.trim().isNotEmpty) search.trim(),
      if (!hasIssn &&
          filters.journal != null &&
          filters.journal!.trim().isNotEmpty)
        filters.journal!.trim(),
      if (filters.author != null && filters.author!.trim().isNotEmpty)
        filters.author!.trim(),
      if (filters.subject != null && filters.subject!.trim().isNotEmpty)
        filters.subject!.trim(),
    ].join(' ');

    if (effectiveSearch.isNotEmpty) {
      queryParams['search'] = effectiveSearch;
    }
    if (filterParts.isNotEmpty) {
      queryParams['filter'] = filterParts.join(',');
    }

    final uri = Uri.parse('${AppConstants.openAlexBaseUrl}/works')
        .replace(queryParameters: queryParams);

    final response = await _client
        .get(uri, headers: _headers)
        .timeout(AppConstants.requestTimeout);

    if (response.statusCode == 429) {
      throw Exception('OpenAlex rate limit reached. Please retry shortly.');
    }
    if (response.statusCode != 200) {
      throw Exception('OpenAlex returned HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final results = json['results'] as List? ?? const [];

    return results
        .whereType<Map<String, dynamic>>()
        .map(_parseWork)
        .where((p) => p.title.isNotEmpty)
        .toList();
  }

  Future<List<Publication>> fetchRelated(String openAlexId) async {
    final shortId = openAlexId.split('/').last;
    if (!shortId.startsWith('W')) return const [];

    final workUri = Uri.parse(
      '${AppConstants.openAlexBaseUrl}/works/$shortId?mailto=${AppConstants.openAlexMailto}',
    );
    final res = await _client
        .get(workUri, headers: _headers)
        .timeout(AppConstants.requestTimeout);
    if (res.statusCode != 200) return const [];

    final work = jsonDecode(res.body) as Map<String, dynamic>;
    final relatedIds = (work['related_works'] as List? ?? const [])
        .take(6)
        .map((e) => e.toString().split('/').last)
        .where((id) => id.startsWith('W'))
        .toList();

    if (relatedIds.isEmpty) return const [];

    final listUri = Uri.parse('${AppConstants.openAlexBaseUrl}/works').replace(
      queryParameters: {
        'filter': 'openalex_id:${relatedIds.join('|')}',
        'per-page': '6',
        'mailto': AppConstants.openAlexMailto,
      },
    );
    final listRes = await _client
        .get(listUri, headers: _headers)
        .timeout(AppConstants.requestTimeout);
    if (listRes.statusCode != 200) return const [];

    final decoded = jsonDecode(listRes.body) as Map<String, dynamic>;
    return (decoded['results'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_parseWork)
        .toList();
  }

  Publication _parseWork(Map<String, dynamic> w) {
    final title = AbstractReconstructor.stripMarkup(
      w['display_name'] as String? ?? w['title'] as String? ?? '',
    );
    final doi = PublicationDeduplicator.normalizeDoi(w['doi'] as String?);
    final ids = w['ids'] as Map<String, dynamic>? ?? const {};
    final pmidRaw = ids['pmid'] as String?;
    final pmid = pmidRaw?.split('/').lastWhere(
      (s) => s.isNotEmpty,
      orElse: () => '',
    );
    final externalId = w['id'] as String?;

    final authorships = w['authorships'] as List? ?? const [];
    final authors = <String>[];
    final affiliations = <String>{};
    for (final a in authorships) {
      if (a is! Map) continue;
      final authorMap = a['author'] as Map?;
      final name = authorMap?['display_name'] as String?;
      if (name != null && name.isNotEmpty) authors.add(name);
      final insts = a['institutions'] as List? ?? const [];
      for (final inst in insts) {
        if (inst is Map && inst['display_name'] != null) {
          affiliations.add(inst['display_name'].toString());
        }
      }
    }

    final primaryLoc = w['primary_location'] as Map<String, dynamic>?;
    final sourceMap = primaryLoc?['source'] as Map<String, dynamic>?;
    final journal = sourceMap?['display_name'] as String? ?? 'OpenAlex Source';

    final bestOa = w['best_oa_location'] as Map<String, dynamic>?;
    final oaMap = w['open_access'] as Map<String, dynamic>?;
    final isOa = oaMap?['is_oa'] as bool? ?? false;
    final pdfUrl = bestOa?['pdf_url'] as String? ??
        primaryLoc?['pdf_url'] as String?;
    final publisherUrl = primaryLoc?['landing_page_url'] as String? ??
        bestOa?['landing_page_url'] as String? ??
        (doi != null ? 'https://doi.org/$doi' : null);

    final abstractInverted =
        w['abstract_inverted_index'] as Map<String, dynamic>?;
    final abstractText =
        AbstractReconstructor.fromInvertedIndex(abstractInverted);

    final concepts = (w['concepts'] as List? ?? const [])
        .whereType<Map>()
        .take(6)
        .map((c) => c['display_name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final primaryTopic = w['primary_topic'] as Map<String, dynamic>?;
    final fieldMap = primaryTopic?['field'] as Map<String, dynamic>?;
    final category = fieldMap?['display_name'] as String? ??
        (concepts.isNotEmpty ? concepts.first : 'Agricultural Sciences');

    final pubDateStr = w['publication_date'] as String?;
    final publishedDate =
        pubDateStr != null ? DateTime.tryParse(pubDateStr) : null;

    final rawType = (w['type'] as String? ?? 'article').replaceAll('-', ' ');
    final publicationType = rawType.isEmpty
        ? 'Journal Article'
        : '${rawType[0].toUpperCase()}${rawType.substring(1)}';

    final refs = (w['referenced_works'] as List? ?? const [])
        .take(15)
        .map((r) => r.toString())
        .toList();

    return Publication(
      id: PublicationDeduplicator.stableId(
        doi: doi,
        pmid: (pmid != null && pmid.isNotEmpty) ? pmid : null,
        externalId: externalId,
        title: title,
      ),
      title: title,
      authors: authors,
      affiliations: affiliations.take(8).toList(),
      journal: journal,
      publishedDate: publishedDate,
      doi: doi,
      pmid: (pmid != null && pmid.isNotEmpty) ? pmid : null,
      externalId: externalId,
      abstractText: abstractText,
      category: category,
      publicationType: publicationType,
      isOpenAccess: isOa,
      citationCount: (w['cited_by_count'] as num?)?.toInt() ?? 0,
      keywords: concepts,
      references: refs,
      publisherUrl: publisherUrl,
      pdfUrl: pdfUrl,
      source: 'OpenAlex',
      fetchedAt: DateTime.now(),
    );
  }
}
