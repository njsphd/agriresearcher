import '../models/publication.dart';

enum FeedTab { latest, recommended, trending }

enum SearchSort { relevance, newest, citations }

class SearchFilters {
  const SearchFilters({
    this.openAccessOnly = false,
    this.yearFrom,
    this.yearTo,
    this.publicationType,
    this.journal,
    this.journalIssn,
    this.subject,
    this.author,
    this.sort = SearchSort.relevance,
  });

  final bool openAccessOnly;
  final int? yearFrom;
  final int? yearTo;
  final String? publicationType;
  final String? journal;
  final String? journalIssn;
  final String? subject;
  final String? author;
  final SearchSort sort;

  SearchFilters copyWith({
    bool? openAccessOnly,
    int? yearFrom,
    int? yearTo,
    String? publicationType,
    String? journal,
    String? journalIssn,
    String? subject,
    String? author,
    SearchSort? sort,
    bool clearYearFrom = false,
    bool clearYearTo = false,
    bool clearType = false,
    bool clearJournal = false,
    bool clearJournalIssn = false,
    bool clearSubject = false,
    bool clearAuthor = false,
  }) {
    return SearchFilters(
      openAccessOnly: openAccessOnly ?? this.openAccessOnly,
      yearFrom: clearYearFrom ? null : (yearFrom ?? this.yearFrom),
      yearTo: clearYearTo ? null : (yearTo ?? this.yearTo),
      publicationType: clearType ? null : (publicationType ?? this.publicationType),
      journal: clearJournal ? null : (journal ?? this.journal),
      journalIssn: clearJournalIssn ? null : (journalIssn ?? this.journalIssn),
      subject: clearSubject ? null : (subject ?? this.subject),
      author: clearAuthor ? null : (author ?? this.author),
      sort: sort ?? this.sort,
    );
  }

  int get activeFilterCount {
    var count = 0;
    if (openAccessOnly) count++;
    if (yearFrom != null || yearTo != null) count++;
    if (publicationType != null && publicationType!.isNotEmpty) count++;
    if ((journal != null && journal!.isNotEmpty) ||
        (journalIssn != null && journalIssn!.isNotEmpty)) {
      count++;
    }
    if (subject != null && subject!.isNotEmpty) count++;
    if (author != null && author!.isNotEmpty) count++;
    return count;
  }
}

abstract class PublicationRepository {
  Future<List<Publication>> fetchFeed({
    required FeedTab tab,
    required List<String> interests,
    required List<String> followedJournals,
    required List<String> followedAuthors,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  });

  Future<List<Publication>> searchPublications({
    required String query,
    SearchFilters filters = const SearchFilters(),
    int page = 1,
    int pageSize = 20,
  });

  Future<Publication> enrichPublication(Publication publication);

  Future<List<Publication>> fetchRelated(Publication publication);

  DateTime? get lastSyncTime;
}
