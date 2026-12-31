import 'package:flutter_test/flutter_test.dart';
import 'package:agriresearcher/core/utils/abstract_reconstructor.dart';
import 'package:agriresearcher/core/utils/citation_formatter.dart';
import 'package:agriresearcher/core/utils/deduplicator.dart';
import 'package:agriresearcher/domain/models/publication.dart';

void main() {
  test('AbstractReconstructor rebuilds OpenAlex inverted index', () {
    final text = AbstractReconstructor.fromInvertedIndex({
      'Genomic': [0],
      'selection': [1],
      'improves': [2],
      'rice': [3],
      'breeding.': [4],
    });
    expect(text, 'Genomic selection improves rice breeding.');
  });

  test('PublicationDeduplicator normalizes DOIs and produces stable IDs', () {
    final a = PublicationDeduplicator.normalizeDoi('https://doi.org/10.1038/s41588-024-0001');
    final b = PublicationDeduplicator.normalizeDoi('DOI: 10.1038/S41588-024-0001');
    expect(a, b);
    expect(
      PublicationDeduplicator.stableId(doi: a, title: 'Title A'),
      PublicationDeduplicator.stableId(doi: b, title: 'Title B'),
    );
  });

  test('CitationFormatter outputs APA, BibTeX, and RIS formats', () {
    final pub = Publication(
      id: 'test1',
      title: 'Genomic prediction in hybrid rice',
      authors: const ['Jane Doe', 'John Smith'],
      journal: 'Rice',
      publishedDate: DateTime(2025, 3, 15),
      doi: '10.1186/s12284-025-00001',
      abstractText: 'Genomic selection improved grain yield prediction.',
      source: 'OpenAlex',
    );
    expect(CitationFormatter.format(pub, CitationFormat.apa), contains('2025'));
    expect(CitationFormatter.format(pub, CitationFormat.bibtex), contains('@article{'));
    expect(CitationFormatter.format(pub, CitationFormat.ris), contains('TY  - JOUR'));
  });
}
