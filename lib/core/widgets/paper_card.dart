import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/models/publication.dart';
import '../theme/app_theme.dart';

class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.publication,
    required this.isBookmarked,
    required this.isRead,
    required this.onTap,
    required this.onBookmarkToggle,
    this.onHide,
    this.onToggleRead,
    this.onArchive,
    this.archiveLabel = 'Archive',
    this.watchedGenes = const [],
  });

  final Publication publication;
  final bool isBookmarked;
  final bool isRead;
  final VoidCallback onTap;
  final VoidCallback onBookmarkToggle;
  final VoidCallback? onHide;
  final VoidCallback? onToggleRead;
  final VoidCallback? onArchive;
  final String archiveLabel;
  final List<String> watchedGenes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = publication;

    final card = Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Journal + date + Open Access badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.journal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (p.isOpenAccess)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.openAccessGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_open_rounded,
                            size: 11,
                            color: AppTheme.openAccessGreen,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Open Access',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.openAccessGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (onHide != null)
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      iconColor: scheme.onSurfaceVariant,
                      onSelected: (value) {
                        if (value == 'hide') onHide!();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'hide',
                          child: Row(
                            children: [
                              Icon(Icons.visibility_off_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Hide irrelevant'),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Title
              Text(
                p.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.28,
                      color: isRead
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
              ),
              const SizedBox(height: 6),
              // Authors & Date
              Text(
                '${p.authorsPreview}  •  ${p.formattedDate}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (p.abstractText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  p.abstractPreview,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.42,
                        color: scheme.onSurface.withValues(alpha: 0.85),
                      ),
                ),
              ],
              const SizedBox(height: 10),
              // Matched Gene / QTL Watchlist badges
              if (watchedGenes.isNotEmpty) ...[
                Builder(
                  builder: (context) {
                    final haystack =
                        '${p.title} ${p.abstractText} ${p.keywords.join(' ')}'
                            .toLowerCase();
                    final matched = watchedGenes
                        .where((g) =>
                            g.trim().isNotEmpty &&
                            haystack.contains(g.toLowerCase()))
                        .toList();
                    if (matched.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: matched.map((gene) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F766E)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFF0F766E)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.biotech_rounded,
                                  size: 12,
                                  color: Color(0xFF0F766E),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  gene,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F766E),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
              // Metadata chips
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MetaPill(label: p.category),
                  _MetaPill(label: p.publicationType),
                  if (p.citationCount > 0)
                    _MetaPill(
                      label: '${p.citationCount} citations',
                      icon: Icons.format_quote_rounded,
                    ),
                  if (p.doi != null && p.doi!.isNotEmpty)
                    _MetaPill(label: 'DOI: ${p.doi}'),
                  _MetaPill(label: p.source),
                ],
              ),
              const SizedBox(height: 8),
              // Action row
              Row(
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 17),
                    label: Text(p.hasPdf ? 'Read PDF' : 'Read paper'),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark',
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: isBookmarked ? scheme.primary : null,
                    ),
                    onPressed: onBookmarkToggle,
                  ),
                  IconButton(
                    tooltip: 'Share paper',
                    icon: const Icon(Icons.share_outlined, size: 20),
                    onPressed: () {
                      final link = p.doi != null
                          ? 'https://doi.org/${p.doi}'
                          : (p.publisherUrl ?? '');
                      SharePlus.instance.share(
                        ShareParams(
                          text: '${p.title}\n${p.journal} (${p.formattedDate})\n$link',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (onToggleRead == null && onArchive == null) return card;

    final DismissDirection direction;
    if (onToggleRead != null && onArchive != null) {
      direction = DismissDirection.horizontal;
    } else if (onToggleRead != null) {
      direction = DismissDirection.startToEnd;
    } else {
      direction = DismissDirection.endToStart;
    }

    return Dismissible(
      key: ValueKey('paper_swipe_${p.id}'),
      direction: direction,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.secondaryEmerald,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isRead
                  ? Icons.mark_email_unread_outlined
                  : Icons.done_all_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              isRead ? 'Unread' : 'Mark Read',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF475569),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              archiveLabel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.archive_outlined, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd && onToggleRead != null) {
          onToggleRead!();
          return false; // spring back with updated read styling
        }
        if (dir == DismissDirection.endToStart && onArchive != null) {
          return true;
        }
        return false;
      },
      onDismissed: (dir) {
        if (dir == DismissDirection.endToStart && onArchive != null) {
          onArchive!();
        }
      },
      child: card,
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: scheme.onSurfaceVariant),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
