import '../../domain/models/publication.dart';

enum CitationFormat { apa, mla, chicago, vancouver, bibtex, ris }

extension CitationFormatLabel on CitationFormat {
  String get label => switch (this) {
    CitationFormat.apa => 'APA',
    CitationFormat.mla => 'MLA',
    CitationFormat.chicago => 'Chicago',
    CitationFormat.vancouver => 'Vancouver',
    CitationFormat.bibtex => 'BibTeX',
    CitationFormat.ris => 'RIS',
  };
}

class CitationFormatter {
  CitationFormatter._();

  static String format(Publication p, CitationFormat format) {
    final year = p.publishedDate?.year.toString() ?? 'n.d.';
    final journal = p.journal.isNotEmpty ? p.journal : 'Preprint / Unknown Journal';
    final doi = p.doi != null && p.doi!.isNotEmpty ? 'https://doi.org/${p.doi}' : '';

    return switch (format) {
      CitationFormat.apa => _apa(p, year, journal, doi),
      CitationFormat.mla => _mla(p, year, journal, doi),
      CitationFormat.chicago => _chicago(p, year, journal, doi),
      CitationFormat.vancouver => _vancouver(p, year, journal, doi),
      CitationFormat.bibtex => _bibtex(p, year, journal),
      CitationFormat.ris => _ris(p, year, journal),
    };
  }

  static String _apa(Publication p, String year, String journal, String doi) {
    final authors = p.authors.isEmpty
        ? 'Unknown Author'
        : p.authors.take(7).join(', ');
    final doiPart = doi.isNotEmpty ? ' $doi' : '';
    return '$authors ($year). ${p.title}. $journal.$doiPart';
  }

  static String _mla(Publication p, String year, String journal, String doi) {
    final authors = p.authors.isEmpty
        ? 'Unknown Author'
        : (p.authors.length > 2 ? '${p.authors.first}, et al.' : p.authors.join(' and '));
    final doiPart = doi.isNotEmpty ? ', $doi' : '';
    return '$authors. "${p.title}." $journal, $year$doiPart.';
  }

  static String _chicago(Publication p, String year, String journal, String doi) {
    final authors = p.authors.isEmpty ? 'Unknown Author' : p.authors.join(', ');
    final doiPart = doi.isNotEmpty ? ' $doi.' : '';
    return '$authors. "$year." "${p.title}." $journal.$doiPart';
  }

  static String _vancouver(Publication p, String year, String journal, String doi) {
    final authors = p.authors.isEmpty
        ? 'Unknown Author'
        : (p.authors.length > 6
            ? '${p.authors.take(6).join(', ')}, et al.'
            : p.authors.join(', '));
    final doiPart = p.doi != null && p.doi!.isNotEmpty ? ' doi:${p.doi}.' : '';
    return '$authors. ${p.title}. $journal. $year.$doiPart';
  }

  static String _bibtex(Publication p, String year, String journal) {
    final firstAuthor = (p.authors.isNotEmpty ? p.authors.first : 'author')
        .split(' ')
        .last
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();
    final key = '${firstAuthor}_$year';
    final authors = p.authors.isNotEmpty ? p.authors.join(' and ') : 'Unknown';
    final doiLine = p.doi != null && p.doi!.isNotEmpty ? '  doi = {${p.doi}},\n' : '';
    final urlLine = p.publisherUrl != null && p.publisherUrl!.isNotEmpty
        ? '  url = {${p.publisherUrl}},\n'
        : '';
    return '@article{$key,\n'
        '  title = {${p.title}},\n'
        '  author = {$authors},\n'
        '  journal = {$journal},\n'
        '  year = {$year},\n'
        '$doiLine'
        '$urlLine'
        '}';
  }

  static String _ris(Publication p, String year, String journal) {
    final buffer = StringBuffer()..writeln('TY  - JOUR');
    for (final author in p.authors) {
      buffer.writeln('AU  - $author');
    }
    buffer
      ..writeln('TI  - ${p.title}')
      ..writeln('JO  - $journal')
      ..writeln('PY  - $year');
    if (p.doi != null && p.doi!.isNotEmpty) {
      buffer.writeln('DO  - ${p.doi}');
    }
    if (p.abstractText.isNotEmpty) {
      buffer.writeln('AB  - ${p.abstractText}');
    }
    if (p.publisherUrl != null && p.publisherUrl!.isNotEmpty) {
      buffer.writeln('UR  - ${p.publisherUrl}');
    }
    buffer.write('ER  -');
    return buffer.toString();
  }
}
