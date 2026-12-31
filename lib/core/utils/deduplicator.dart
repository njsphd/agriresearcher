import 'dart:convert';
import 'package:crypto/crypto.dart';

class PublicationDeduplicator {
  PublicationDeduplicator._();

  static String? normalizeDoi(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var cleaned = raw.trim().toLowerCase();
    cleaned = cleaned
        .replaceFirst(RegExp(r'^https?://(dx\.)?doi\.org/'), '')
        .replaceFirst(RegExp(r'^doi:\s*'), '')
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  static String normalizeTitle(String title) {
    return title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Produces a stable Firestore/Hive document ID preferring DOI, then PMID, then title hash.
  static String stableId({
    String? doi,
    String? pmid,
    String? externalId,
    required String title,
  }) {
    final normDoi = normalizeDoi(doi);
    if (normDoi != null) {
      return 'doi_${sha1.convert(utf8.encode(normDoi)).toString().substring(0, 16)}';
    }
    if (pmid != null && pmid.trim().isNotEmpty) {
      return 'pmid_${pmid.trim()}';
    }
    if (externalId != null && externalId.trim().isNotEmpty) {
      return 'ext_${sha1.convert(utf8.encode(externalId.trim())).toString().substring(0, 16)}';
    }
    final normTitle = normalizeTitle(title);
    return 'ttl_${sha1.convert(utf8.encode(normTitle)).toString().substring(0, 16)}';
  }
}
