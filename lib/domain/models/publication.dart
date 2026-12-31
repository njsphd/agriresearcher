import 'package:intl/intl.dart';

class Publication {
  const Publication({
    required this.id,
    required this.title,
    required this.authors,
    required this.journal,
    required this.abstractText,
    required this.source,
    this.affiliations = const [],
    this.publishedDate,
    this.doi,
    this.pmid,
    this.pmcid,
    this.externalId,
    this.category = 'Agricultural Sciences',
    this.publicationType = 'Journal Article',
    this.isOpenAccess = false,
    this.citationCount = 0,
    this.keywords = const [],
    this.references = const [],
    this.publisherUrl,
    this.pdfUrl,
    this.isDemo = false,
    this.fetchedAt,
  });

  final String id;
  final String title;
  final List<String> authors;
  final List<String> affiliations;
  final String journal;
  final DateTime? publishedDate;
  final String? doi;
  final String? pmid;
  final String? pmcid;
  final String? externalId;
  final String abstractText;
  final String category;
  final String publicationType;
  final bool isOpenAccess;
  final int citationCount;
  final List<String> keywords;
  final List<String> references;
  final String? publisherUrl;
  final String? pdfUrl;
  final String source; // 'OpenAlex' | 'Europe PMC' | 'Crossref' | 'PubMed'
  final bool isDemo;
  final DateTime? fetchedAt;

  String get formattedDate {
    if (publishedDate == null) return 'Date unavailable';
    return DateFormat('dd MMM yyyy').format(publishedDate!);
  }

  String get authorsPreview {
    if (authors.isEmpty) return 'Unknown authors';
    if (authors.length <= 3) return authors.join(', ');
    return '${authors.take(3).join(', ')} et al.';
  }

  String get abstractPreview {
    if (abstractText.isEmpty) return 'Abstract not provided by the source.';
    if (abstractText.length <= 240) return abstractText;
    return '${abstractText.substring(0, 237).trimRight()}...';
  }

  bool get hasPdf => pdfUrl != null && pdfUrl!.isNotEmpty;

  Publication copyWith({
    String? abstractText,
    List<String>? keywords,
    List<String>? references,
    List<String>? affiliations,
    String? pdfUrl,
    String? publisherUrl,
    int? citationCount,
    bool? isOpenAccess,
    String? category,
    DateTime? fetchedAt,
  }) {
    return Publication(
      id: id,
      title: title,
      authors: authors,
      affiliations: affiliations ?? this.affiliations,
      journal: journal,
      publishedDate: publishedDate,
      doi: doi,
      pmid: pmid,
      pmcid: pmcid,
      externalId: externalId,
      abstractText: abstractText ?? this.abstractText,
      category: category ?? this.category,
      publicationType: publicationType,
      isOpenAccess: isOpenAccess ?? this.isOpenAccess,
      citationCount: citationCount ?? this.citationCount,
      keywords: keywords ?? this.keywords,
      references: references ?? this.references,
      publisherUrl: publisherUrl ?? this.publisherUrl,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      source: source,
      isDemo: isDemo,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  /// Merge metadata from another source representing the same publication.
  Publication mergeWith(Publication other) {
    return Publication(
      id: id,
      title: title.length >= other.title.length ? title : other.title,
      authors: authors.isNotEmpty ? authors : other.authors,
      affiliations: affiliations.isNotEmpty ? affiliations : other.affiliations,
      journal: journal.isNotEmpty ? journal : other.journal,
      publishedDate: publishedDate ?? other.publishedDate,
      doi: doi ?? other.doi,
      pmid: pmid ?? other.pmid,
      pmcid: pmcid ?? other.pmcid,
      externalId: externalId ?? other.externalId,
      abstractText: abstractText.length >= other.abstractText.length
          ? abstractText
          : other.abstractText,
      category: category.isNotEmpty ? category : other.category,
      publicationType: publicationType.isNotEmpty
          ? publicationType
          : other.publicationType,
      isOpenAccess: isOpenAccess || other.isOpenAccess,
      citationCount: citationCount >= other.citationCount
          ? citationCount
          : other.citationCount,
      keywords: {...keywords, ...other.keywords}.toList(),
      references: references.isNotEmpty ? references : other.references,
      publisherUrl: publisherUrl ?? other.publisherUrl,
      pdfUrl: pdfUrl ?? other.pdfUrl,
      source: source == other.source ? source : '$source, ${other.source}',
      isDemo: isDemo && other.isDemo,
      fetchedAt: fetchedAt ?? other.fetchedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'authors': authors,
    'affiliations': affiliations,
    'journal': journal,
    'publishedDate': publishedDate?.toIso8601String(),
    'doi': doi,
    'pmid': pmid,
    'pmcid': pmcid,
    'externalId': externalId,
    'abstractText': abstractText,
    'category': category,
    'publicationType': publicationType,
    'isOpenAccess': isOpenAccess,
    'citationCount': citationCount,
    'keywords': keywords,
    'references': references,
    'publisherUrl': publisherUrl,
    'pdfUrl': pdfUrl,
    'source': source,
    'isDemo': isDemo,
    'fetchedAt': fetchedAt?.toIso8601String(),
  };

  factory Publication.fromJson(Map<String, dynamic> json) => Publication(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? 'Untitled Publication',
    authors: List<String>.from(json['authors'] as List? ?? const []),
    affiliations: List<String>.from(json['affiliations'] as List? ?? const []),
    journal: json['journal'] as String? ?? '',
    publishedDate: json['publishedDate'] != null
        ? DateTime.tryParse(json['publishedDate'] as String)
        : null,
    doi: json['doi'] as String?,
    pmid: json['pmid'] as String?,
    pmcid: json['pmcid'] as String?,
    externalId: json['externalId'] as String?,
    abstractText: json['abstractText'] as String? ?? '',
    category: json['category'] as String? ?? 'Agricultural Sciences',
    publicationType: json['publicationType'] as String? ?? 'Journal Article',
    isOpenAccess: json['isOpenAccess'] as bool? ?? false,
    citationCount: (json['citationCount'] as num?)?.toInt() ?? 0,
    keywords: List<String>.from(json['keywords'] as List? ?? const []),
    references: List<String>.from(json['references'] as List? ?? const []),
    publisherUrl: json['publisherUrl'] as String?,
    pdfUrl: json['pdfUrl'] as String?,
    source: json['source'] as String? ?? 'OpenAlex',
    isDemo: json['isDemo'] as bool? ?? false,
    fetchedAt: json['fetchedAt'] != null
        ? DateTime.tryParse(json['fetchedAt'] as String)
        : null,
  );
}
