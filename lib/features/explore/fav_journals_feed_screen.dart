import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/disciplines.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/paper_card.dart';
import '../../core/widgets/skeleton_card.dart';
import '../../domain/models/publication.dart';
import '../../domain/repositories/publication_repository.dart';
import '../../providers/app_providers.dart';
import '../paper_detail/paper_detail_screen.dart';

/// Combined chronological digest feed across all starred Fav. Journals.
class FavJournalsFeedScreen extends ConsumerStatefulWidget {
  const FavJournalsFeedScreen({super.key});

  @override
  ConsumerState<FavJournalsFeedScreen> createState() =>
      _FavJournalsFeedScreenState();
}

class _FavJournalsFeedScreenState extends ConsumerState<FavJournalsFeedScreen> {
  List<Publication> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final prefs = ref.read(preferencesProvider);
    final favNames = prefs.favoriteJournals;
    if (favNames.isEmpty) {
      setState(() {
        _items = const [];
        _loading = false;
      });
      return;
    }

    final allJournals = [
      ...AppDisciplines.featuredJournals,
      ...prefs.customJournals.map(
        (m) => JournalSuggestion(
          id: m['id'] ?? '',
          name: m['name'] ?? '',
          coverTitle: m['name'] ?? '',
          publisher: m['publisher'] ?? '',
          publisherShort: m['publisher'] ?? '',
          issn: m['issn'] ?? '',
          discipline: m['discipline'] ?? '',
          coverColor: 0xFF0B6E5C,
          accentColor: 0xFF1EA886,
        ),
      ),
    ];

    final repo = ref.read(publicationRepositoryProvider);
    final merged = <String, Publication>{};

    try {
      final targets = allJournals
          .where((j) => favNames.contains(j.name))
          .take(8)
          .toList();

      final lists = await Future.wait(
        targets.map((j) {
          final hasIssn = j.issn.trim().isNotEmpty;
          return repo
              .searchPublications(
                query: j.isAgriSection
                    ? 'agriculture OR crop OR plant OR rice OR wheat OR maize OR breeding OR genetics'
                    : (hasIssn ? '' : j.name),
                filters: SearchFilters(
                  journal: j.name,
                  journalIssn: hasIssn ? j.issn : null,
                  sort: SearchSort.newest,
                ),
                pageSize: 6,
              )
              .catchError((_) => const <Publication>[]);
        }),
      );

      for (final list in lists) {
        for (final p in list) {
          final existing = merged[p.id];
          merged[p.id] = existing == null ? p : existing.mergeWith(p);
        }
      }

      final sorted = merged.values.toList()
        ..sort((a, b) => (b.publishedDate ?? DateTime(1900))
            .compareTo(a.publishedDate ?? DateTime(1900)));

      if (!mounted) return;
      setState(() {
        _items = sorted;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider).map((p) => p.id).toSet();
    final annotations = ref.watch(annotationsProvider);
    final watchedGenes = ref.watch(preferencesProvider).watchedGenes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Fav. Journals Feed'),
        actions: [
          IconButton(
            tooltip: 'Refresh digest',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: 4,
              itemBuilder: (_, _) => const SkeletonCard(),
            )
          : _error != null
              ? EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Could not load journal digest',
                  message: _error!,
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              : _items.isEmpty
                  ? const EmptyState(
                      icon: Icons.star_outline_rounded,
                      title: 'No articles yet',
                      message:
                          'Star your important journals in Explore → Journals to see their latest papers combined here.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _items.length,
                        itemBuilder: (context, i) {
                          final pub = _items[i];
                          final isRead = annotations[pub.id]?.isRead ?? false;
                          return PaperCard(
                            publication: pub,
                            isBookmarked: bookmarks.contains(pub.id),
                            isRead: isRead,
                            watchedGenes: watchedGenes,
                            onTap: () {
                              ref.read(annotationsProvider.notifier).markRead(pub);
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
                            onToggleRead: () => ref
                                .read(annotationsProvider.notifier)
                                .markRead(pub, isRead: !isRead),
                            onArchive: () {
                              ref.read(archivedProvider.notifier).archive(pub);
                              setState(() {
                                _items = _items
                                    .where((p) => p.id != pub.id)
                                    .toList();
                              });
                            },
                          );
                        },
                      ),
                    ),
    );
  }
}
