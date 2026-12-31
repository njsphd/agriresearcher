import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider);
    final collections = ref.watch(collectionsProvider);
    final history = ref.watch(readingHistoryProvider);
    final annotations = ref.watch(annotationsProvider);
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
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Saved Library'),
          actions: [
            PopupMenuButton<CitationFormat>(
              tooltip: 'Export all citations',
              icon: const Icon(Icons.download_rounded),
              onSelected: (f) => _exportAllCitations(bookmarks, f),
              itemBuilder: (_) => CitationFormat.values
                  .map((f) => PopupMenuItem(
                        value: f,
                        child: Text('Copy all as ${f.label}'),
                      ))
                  .toList(),
            ),
            IconButton(
              tooltip: 'New collection',
              icon: const Icon(Icons.create_new_folder_outlined),
              onPressed: _showCreateCollectionDialog,
            ),
          ],
          bottom: TabBar(
            labelColor: scheme.primary,
            indicatorColor: scheme.primary,
            tabs: [
              Tab(text: 'Bookmarks (${bookmarks.length})'),
              Tab(text: 'Collections (${collections.length})'),
              Tab(text: 'History (${history.length})'),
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
                              archiveLabel: 'Remove',
                              onArchive: () {
                                ref.read(bookmarksProvider.notifier).toggle(pub);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Removed from Saved.'),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      onPressed: () => ref
                                          .read(bookmarksProvider.notifier)
                                          .toggle(pub),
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
                        isBookmarked:
                            bookmarks.any((b) => b.id == pub.id),
                        isRead: true,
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
          ],
        ),
      ),
    );
  }
}
