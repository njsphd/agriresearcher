import 'dart:async';

import '../../core/constants/app_constants.dart';
import '../../core/constants/disciplines.dart';
import '../../domain/models/publication.dart';
import '../../domain/repositories/publication_repository.dart';
import '../local/local_storage_service.dart';
import '../remote/crossref_api.dart';
import '../remote/europe_pmc_api.dart';
import '../remote/openalex_api.dart';
import '../remote/pubmed_api.dart';

class PublicationRepositoryImpl implements PublicationRepository {
  PublicationRepositoryImpl({
    required LocalStorageService storage,
    OpenAlexApi? openAlex,
    EuropePmcApi? europePmc,
    CrossrefApi? crossref,
    PubMedApi? pubMed,
  })  : _storage = storage,
        _openAlex = openAlex ?? OpenAlexApi(),
        _europePmc = europePmc ?? EuropePmcApi(),
        _crossref = crossref ?? CrossrefApi(),
        _pubMed = pubMed ?? PubMedApi();

  final LocalStorageService _storage;
  final OpenAlexApi _openAlex;
  final EuropePmcApi _europePmc;
  final CrossrefApi _crossref;
  final PubMedApi _pubMed;

  @override
  DateTime? get lastSyncTime => _storage.getLastSyncTime();

  List<String> _resolveInterestTerms(List<String> interests) {
    final terms = <String>[];
    for (final id in interests) {
      final match = AppDisciplines.all.where((d) => d.id == id);
      final raw = match.isNotEmpty ? match.first.name : id;
      final cleaned = raw
          .replaceAll(RegExp(r'\bresearch\b', caseSensitive: false), '')
          .trim();
      if (cleaned.isNotEmpty &&
          !terms.any((t) => t.toLowerCase() == cleaned.toLowerCase())) {
        terms.add(cleaned);
      }
    }
    if (terms.isEmpty) {
      return const ['Oryza sativa', 'genomic selection', 'plant breeding'];
    }
    return terms;
  }

  String _buildInterestQuery(
    List<String> interests,
    List<String> followedJournals,
    List<String> followedAuthors,
  ) {
    final terms = _resolveInterestTerms(interests);
    final quoted = [
      ...terms.take(4).map((t) => '"$t"'),
      ...followedAuthors.take(1).map((a) => '"$a"'),
    ];
    if (quoted.isEmpty) {
      return '"Oryza sativa" OR "genomic selection" OR "plant breeding"';
    }
    return quoted.join(' OR ');
  }

  bool _isRelevant(
    Publication p,
    List<String> resolvedTerms,
    List<String> followedJournals,
    List<String> followedAuthors,
  ) {
    final haystack =
        '${p.title} ${p.abstractText} ${p.keywords.join(' ')} ${p.journal}'
            .toLowerCase();

    for (final term in resolvedTerms) {
      final lower = term.toLowerCase();
      if (lower.isNotEmpty && haystack.contains(lower)) return true;
      // Match multi-word phrases when all meaningful tokens appear
      final tokens = lower
          .split(RegExp(r'\s+'))
          .where((t) => t.length >= 4)
          .toList();
      if (tokens.length >= 2 && tokens.every(haystack.contains)) {
        return true;
      }
    }
    if (followedJournals
        .any((j) => p.journal.toLowerCase().contains(j.toLowerCase()))) {
      return true;
    }
    for (final author in followedAuthors) {
      if (p.authors
          .any((a) => a.toLowerCase().contains(author.toLowerCase()))) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<List<Publication>> fetchFeed({
    required FeedTab tab,
    required List<String> interests,
    required List<String> followedJournals,
    required List<String> followedAuthors,
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
    bool forceRefresh = false,
  }) async {
    final cacheKey =
        'feed_v3_${tab.name}_p${page}_${interests.take(3).join('_')}';

    if (!forceRefresh && page == 1) {
      final cached = _storage.readCachedFeed(cacheKey);
      if (cached != null &&
          cached.items.isNotEmpty &&
          DateTime.now().difference(cached.timestamp) <
              AppConstants.cacheMaxAge) {
        return _filterHidden(cached.items);
      }
    }

    final resolvedTerms = _resolveInterestTerms(interests);
    final query = _buildInterestQuery(
      interests,
      followedJournals,
      followedAuthors,
    );

    final sortParam = switch (tab) {
      FeedTab.latest => 'publication_date:desc',
      FeedTab.recommended => 'relevance_score:desc',
      FeedTab.trending => 'cited_by_count:desc',
    };

    final epmcSort = switch (tab) {
      FeedTab.latest => 'P_PDATE_D desc',
      FeedTab.recommended => 'AUTH_FIRST desc',
      FeedTab.trending => 'CITED desc',
    };

    final yearFrom = tab == FeedTab.trending ? DateTime.now().year - 2 : null;
    final filters = yearFrom != null
        ? SearchFilters(yearFrom: yearFrom)
        : const SearchFilters();

    final merged = <String, Publication>{};
    Object? lastError;

    // Fetch OpenAlex and Europe PMC in parallel, gracefully tolerating one failing
    final results = await Future.wait([
      _openAlex
          .fetchWorks(
            search: query,
            filters: filters,
            sort: sortParam,
            page: page,
            pageSize: pageSize,
          )
          .then<List<Publication>>((v) => v, onError: (e) {
        lastError = e;
        return const <Publication>[];
      }),
      _europePmc
          .search(
            query: query,
            titleAbsTerms: [
              ...resolvedTerms.take(4),
              ...followedAuthors.take(1),
            ],
            yearFrom: yearFrom,
            page: page,
            pageSize: (pageSize / 2).ceil(),
            sort: epmcSort,
          )
          .then<List<Publication>>((v) => v, onError: (e) {
        lastError = e;
        return const <Publication>[];
      }),
    ]);

    for (final list in results) {
      for (final pub in list) {
        final existing = merged[pub.id];
        merged[pub.id] = existing == null ? pub : existing.mergeWith(pub);
      }
    }

    // Remove clearly off-topic papers (e.g. cardiology/neurology papers leaking from broad matches)
    final deduplicated = merged.values
        .where((p) => _isRelevant(
              p,
              resolvedTerms,
              followedJournals,
              followedAuthors,
            ))
        .toList();

    if (deduplicated.isEmpty) {
      // Fallback to stale cache if offline or rate-limited
      final cached = _storage.readCachedFeed(cacheKey);
      if (cached != null && cached.items.isNotEmpty) {
        return _filterHidden(cached.items);
      }
      if (lastError != null) {
        throw Exception(
          'Unable to load publications right now. Check your connection and try again.',
        );
      }
      return const [];
    }

    // Rank results according to the active tab
    switch (tab) {
      case FeedTab.latest:
        deduplicated.sort((a, b) =>
            (b.publishedDate ?? DateTime(1900))
                .compareTo(a.publishedDate ?? DateTime(1900)));
      case FeedTab.trending:
        deduplicated.sort(
          (a, b) => b.citationCount.compareTo(a.citationCount),
        );
      case FeedTab.recommended:
        deduplicated.sort((a, b) => _recommendationScore(
              b,
              resolvedTerms,
              followedJournals,
              followedAuthors,
            ).compareTo(_recommendationScore(
              a,
              resolvedTerms,
              followedJournals,
              followedAuthors,
            )));
    }

    if (page == 1) {
      await _storage.cacheFeed(cacheKey, deduplicated);
      await _storage.setLastSyncTime(DateTime.now());
    }

    return _filterHidden(deduplicated);
  }

  double _recommendationScore(
    Publication p,
    List<String> interests,
    List<String> followedJournals,
    List<String> followedAuthors,
  ) {
    var score = 0.0;
    final haystack =
        '${p.title} ${p.abstractText} ${p.keywords.join(' ')}'.toLowerCase();

    for (final kw in interests) {
      if (kw.trim().isNotEmpty && haystack.contains(kw.toLowerCase())) {
        score += 10;
      }
    }
    if (followedJournals
        .any((j) => p.journal.toLowerCase().contains(j.toLowerCase()))) {
      score += 15;
    }
    for (final author in followedAuthors) {
      if (p.authors
          .any((a) => a.toLowerCase().contains(author.toLowerCase()))) {
        score += 20;
      }
    }
    if (p.publishedDate != null) {
      final daysOld = DateTime.now().difference(p.publishedDate!).inDays;
      score += (365 - daysOld.clamp(0, 365)) / 30.0;
    }
    score += (p.citationCount.clamp(0, 200)) / 40.0;
    if (p.isOpenAccess) score += 3;
    return score;
  }

  @override
  Future<List<Publication>> searchPublications({
    required String query,
    SearchFilters filters = const SearchFilters(),
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    final trimmed = query.trim();
    final hasJournalIssn =
        filters.journalIssn != null && filters.journalIssn!.trim().isNotEmpty;
    if (trimmed.isEmpty && !hasJournalIssn) return const [];

    // Direct DOI lookup via Crossref when query looks like a DOI
    if (trimmed.startsWith('10.') && trimmed.contains('/')) {
      final byDoi = await _crossref.fetchByDoi(trimmed);
      if (byDoi != null) return [byDoi];
    }

    final sortParam = switch (filters.sort) {
      SearchSort.relevance => 'relevance_score:desc',
      SearchSort.newest => 'publication_date:desc',
      SearchSort.citations => 'cited_by_count:desc',
    };

    final epmcSort = switch (filters.sort) {
      SearchSort.relevance => 'AUTH_FIRST desc',
      SearchSort.newest => 'P_PDATE_D desc',
      SearchSort.citations => 'CITED desc',
    };

    final merged = <String, Publication>{};
    final futures = <Future<List<Publication>>>[
      _openAlex
          .fetchWorks(
            search: trimmed,
            filters: filters,
            sort: sortParam,
            page: page,
            pageSize: pageSize,
          )
          .catchError((_) => const <Publication>[]),
      _europePmc
          .search(
            query: trimmed,
            journalIssn: hasJournalIssn ? filters.journalIssn : null,
            page: page,
            pageSize: (pageSize / 2).ceil(),
            sort: epmcSort,
            openAccessOnly: filters.openAccessOnly,
          )
          .catchError((_) => const <Publication>[]),
      if (page == 1 && !hasJournalIssn)
        _pubMed
            .search(query: trimmed, maxResults: 6)
            .catchError((_) => const <Publication>[]),
    ];

    final lists = await Future.wait(futures);
    for (final list in lists) {
      for (final p in list) {
        final existing = merged[p.id];
        merged[p.id] = existing == null ? p : existing.mergeWith(p);
      }
    }

    final items = merged.values.toList();
    if (filters.sort == SearchSort.newest) {
      items.sort((a, b) => (b.publishedDate ?? DateTime(1900))
          .compareTo(a.publishedDate ?? DateTime(1900)));
    } else if (filters.sort == SearchSort.citations) {
      items.sort((a, b) => b.citationCount.compareTo(a.citationCount));
    }
    return items;
  }

  @override
  Future<Publication> enrichPublication(Publication publication) async {
    if (publication.doi == null || publication.doi!.isEmpty) {
      return publication;
    }
    try {
      final crossref = await _crossref.fetchByDoi(publication.doi!);
      if (crossref != null) {
        return publication.mergeWith(crossref);
      }
    } catch (_) {}
    return publication;
  }

  @override
  Future<List<Publication>> fetchRelated(Publication publication) async {
    if (publication.externalId != null &&
        publication.externalId!.contains('openalex.org')) {
      try {
        final related = await _openAlex.fetchRelated(publication.externalId!);
        if (related.isNotEmpty) return related;
      } catch (_) {}
    }
    final fallbackQuery = publication.keywords.isNotEmpty
        ? publication.keywords.take(2).join(' ')
        : publication.title.split(' ').take(5).join(' ');
    try {
      final res = await _openAlex.fetchWorks(
        search: fallbackQuery,
        pageSize: 6,
      );
      return res.where((p) => p.id != publication.id).toList();
    } catch (_) {
      return const [];
    }
  }

  List<Publication> _filterHidden(List<Publication> items) {
    final hidden = _storage.getHiddenIds();
    if (hidden.isEmpty) return items;
    return items.where((p) => !hidden.contains(p.id)).toList();
  }
}
