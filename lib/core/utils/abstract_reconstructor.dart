/// Reconstructs plain-text abstracts from OpenAlex's `abstract_inverted_index`.
class AbstractReconstructor {
  AbstractReconstructor._();

  static String fromInvertedIndex(Map<String, dynamic>? invertedIndex) {
    if (invertedIndex == null || invertedIndex.isEmpty) return '';

    final wordByPosition = <int, String>{};
    var maxIndex = -1;

    invertedIndex.forEach((word, positions) {
      if (positions is List) {
        for (final pos in positions) {
          if (pos is int && pos >= 0) {
            wordByPosition[pos] = word;
            if (pos > maxIndex) maxIndex = pos;
          }
        }
      }
    });

    if (maxIndex < 0) return '';

    final buffer = StringBuffer();
    for (var i = 0; i <= maxIndex; i++) {
      final token = wordByPosition[i];
      if (token != null) {
        if (buffer.isNotEmpty) buffer.write(' ');
        buffer.write(token);
      }
    }
    return buffer.toString().trim();
  }

  /// Strips basic HTML/XML tags (e.g., `<jats:p>`, `<i>`) returned by Europe PMC/Crossref.
  static String stripMarkup(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    return raw
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
