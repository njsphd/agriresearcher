import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/citation_formatter.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/paper_card.dart';
import '../../domain/models/publication.dart';
import '../../providers/app_providers.dart';
import '../paper_detail/paper_detail_screen.dart';

class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  String _search = '';

  void _showCreateCollectionDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Collection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Collection Name',
                hintText: 'e.g. Rice Genomic Selection',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(collectionsProvider.notifier)
                  .create(nameCtrl.text, description: descCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _exportAllCitations(List<Publication> papers, CitationFormat format) {
    if (papers.isEmpty) return;
    final combined = papers
        .map((p) => CitationFormatter.format(p, format))
        .join('\n\n');
    Clipboard.setData(ClipboardData(text: combined));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${papers.length} ${format.label} citations to clipboard.',
        ),
      ),
    );
  }

  Future<void> _exportCitationFile(
    List<Publication> papers,
    CitationFormat format,
  ) async {
    if (papers.isEmpty) return;
    final ext = format == CitationFormat.bibtex ? 'bib' : 'ris';
    final content = papers
        .map((p) => CitationFormatter.format(p, format))
        .join('\n\n');
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/agriresearcher_library.$ext');
      await file.writeAsString(content, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'AgriResearcher Library (.$ext)',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export .$ext file: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider);
    final collections = ref.watch(collectionsProvider);
    final history = ref.watch(readingHistoryProvider);
    final archived = ref.watch(archivedProvider);
    final annotations = ref.watch(annotationsProvider);
    final watchedGenes = ref.watch(preferencesProvider).watchedGenes;
    final scheme = Theme.of(context).colorScheme;

    final filtered = _search.trim().isEmpty
        ? bookmarks
        : bookmarks.where((p) {
            final q = _search.toLowerCase();
            final note = annotations[p.id]?.note.toLowerCase() ?? '';
            return p.title.toLowerCase().contains(q) ||
                p.journal.toLowerCase().contains(q) ||
                p.authors.join(' ').toLowerCase().contains(q) ||
                note.contains(q);
          }).toList();

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Saved Library'),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Export citations',
              icon: const Icon(Icons.download_rounded),
              onSelected: (value) {
                if (value == 'file_bib') {
                  _exportCitationFile(bookmarks, CitationFormat.bibtex);
                } else if (value == 'file_ris') {
                  _exportCitationFile(bookmarks, CitationFormat.ris);
                } else {
                  final fmt = CitationFormat.values.firstWhere(
                    (f) => f.name == value,
                  );
                  _exportAllCitations(bookmarks, fmt);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'file_bib',
                  child: Text('Export .bib file (Zotero/Mendeley)'),
                ),
                const PopupMenuItem(
                  value: 'file_ris',
                  child: Text('Export .ris file (EndNote/Zotero)'),
                ),
                const PopupMenuDivider(),
                ...CitationFormat.values.map(
                  (f) => PopupMenuItem(
                    value: f.name,
                    child: Text('Copy all as ${f.label}'),
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: 'New collection',
              icon: const Icon(Icons.create_new_folder_outlined),
              onPressed: _showCreateCollectionDialog,
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: scheme.primary,
            indicatorColor: scheme.primary,
            tabs: [
              Tab(text: 'Bookmarks (${bookmarks.length})'),
              Tab(text: 'Collections (${collections.length})'),
              Tab(text: 'History (${history.length})'),
              Tab(text: 'Archive (${archived.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Bookmarks tab
            Column(
              children: [
                if (bookmarks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search saved papers or notes...',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                Expanded(
                  child: filtered.isEmpty
                      ? const EmptyState(
                          icon: Icons.bookmark_border_rounded,
                          title: 'No saved publications',
                          message:
                              'Bookmark papers from Discover or Search to read offline, add notes, and export citations.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final pub = filtered[i];
                            final isRead = annotations[pub.id]?.isRead ?? false;
                            return PaperCard(
                              publication: pub,
                              isBookmarked: true,
                              isRead: isRead,
                              watchedGenes: watchedGenes,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PaperDetailScreen(publication: pub),
                                  ),
                                );
                              },
                              onBookmarkToggle: () => ref
                                  .read(bookmarksProvider.notifier)
                                  .toggle(pub),
                              onToggleRead: () {
                                final next = !isRead;
                                ref
                                    .read(annotationsProvider.notifier)
                                    .markRead(pub, isRead: next);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      next
                                          ? 'Marked as read.'
                                          : 'Marked as unread.',
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              archiveLabel: 'Archive',
                              onArchive: () {
                                ref.read(bookmarksProvider.notifier).toggle(pub);
                                ref.read(archivedProvider.notifier).archive(pub);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Moved to Archive.'),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      onPressed: () {
                                        ref
                                            .read(archivedProvider.notifier)
                                            .unarchive(pub.id);
                                        ref
                                            .read(bookmarksProvider.notifier)
                                            .toggle(pub);
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),

            // Collections tab
            collections.isEmpty
                ? EmptyState(
                    icon: Icons.folder_open_rounded,
                    title: 'No collections yet',
                    message:
                        'Organize papers into reading lists like QTL Mapping, Hybrid Rice, or Literature Review.',
                    actionLabel: 'Create Collection',
                    onAction: _showCreateCollectionDialog,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: collections.length,
                    itemBuilder: (context, i) {
                      final col = collections[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: scheme.primaryContainer,
                            child: Icon(Icons.folder_rounded, color: scheme.primary),
                          ),
                          title: Text(
                            col.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            col.description.isNotEmpty
                                ? '${col.description} • ${col.publicationIds.length} papers'
                                : '${col.publicationIds.length} papers',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => ref
                                .read(collectionsProvider.notifier)
                                .delete(col.id),
                          ),
                        ),
                      );
                    },
                  ),

            // Reading history tab
            history.isEmpty
                ? const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No reading history',
                    message: 'Publications you open will appear here.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: history.length,
                    itemBuilder: (context, i) {
                      final pub = history[i];
                      return PaperCard(
                        publication: pub,
                        isBookmarked: bookmarks.any((b) => b.id == pub.id),
                        isRead: true,
                        watchedGenes: watchedGenes,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PaperDetailScreen(publication: pub),
                            ),
                          );
                        },
                        onBookmarkToggle: () =>
                            ref.read(bookmarksProvider.notifier).toggle(pub),
                      );
                    },
                  ),

            // Archive tab
            archived.isEmpty
                ? const EmptyState(
                    icon: Icons.archive_outlined,
                    title: 'Archive is empty',
                    message:
                        'Swipe left on any paper in Discover, Search, or Saved to move it here. You can restore it anytime.',
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${archived.length} archived papers',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => ref
                                  .read(archivedProvider.notifier)
                                  .clearAll(),
                              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                              label: const Text('Clear all'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: archived.length,
                          itemBuilder: (context, i) {
                            final pub = archived[i];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 5,
                              ),
                              child: ListTile(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          PaperDetailScreen(publication: pub),
                                    ),
                                  );
                                },
                                title: Text(
                                  pub.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${pub.journal} • ${pub.formattedDate}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: FilledButton.tonal(
                                  onPressed: () {
                                    ref
                                        .read(archivedProvider.notifier)
                                        .unarchive(pub.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Restored from archive.'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: const Text('Restore'),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
