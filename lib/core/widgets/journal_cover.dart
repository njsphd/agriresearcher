import 'package:flutter/material.dart';

import '../constants/disciplines.dart';

/// Miniature academic journal cover card rendered natively with crisp typography,
/// subject-matched palette, publisher header stripe, and subtle geometric accent.
class JournalCover extends StatelessWidget {
  const JournalCover({
    super.key,
    required this.journal,
    this.width = 74,
    this.height = 98,
  });

  final JournalSuggestion journal;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final primary = Color(journal.coverColor);
    final accent = Color(journal.accentColor);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, accent],
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.28),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle decorative botanical circle watermark
          Positioned(
            right: -18,
            bottom: -18,
            child: Container(
              width: width * 0.78,
              height: width * 0.78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            right: -6,
            top: 22,
            child: Icon(
              journal.isOpenAccess
                  ? Icons.lock_open_rounded
                  : Icons.eco_rounded,
              size: 28,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          // Publisher header bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: Colors.black.withValues(alpha: 0.24),
              child: Text(
                journal.publisherShort.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 6.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
          // Main cover title
          Positioned(
            top: 19,
            left: 6,
            right: 6,
            bottom: 18,
            child: Text(
              journal.coverTitle,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.2,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.1,
              ),
            ),
          ),
          // Bottom white spine accent + ISSN
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: Colors.white.withValues(alpha: 0.92),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      journal.isOpenAccess ? 'OPEN' : journal.issn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: primary,
                        fontSize: 6.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  if (journal.isOpenAccess)
                    Icon(
                      Icons.circle,
                      size: 5,
                      color: const Color(0xFF15803D),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
