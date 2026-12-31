import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/paper_card.dart';
import '../../core/widgets/skeleton_card.dart';
import '../../domain/models/publication.dart';
import '../../domain/repositories/publication_repository.dart';
import '../../providers/app_providers.dart';
import '../paper_detail/paper_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    this.initialQuery = '',
    this.initialFilters,
    this.journalTitle,
  });

  final String initialQuery;
  final SearchFilters? initialFilters;
  final String? journalTitle;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  final ScrollController _scrollController = ScrollController();

  Timer? _debounce;
  List<Publication> _results = [];
  late SearchFilters _filters = widget.initialFilters ?? const SearchFilters();
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _page = 1;
  bool _hasMore = true;
  String? _error;

  bool get _hasJournalScope =>
      _filters.journalIssn != null && _filters.journalIssn!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.initialQuery.trim().isNotEmpty || _hasJournalScope) {
      Future.microtask(() => _runSearch(reset: true));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 300 &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore &&
        (_controller.text.trim().isNotEmpty || _hasJournalScope)) {
      _runSearch(reset: false);
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (value.trim().isNotEmpty || _hasJournalScope) {
        _runSearch(reset: true);
      } else {
        setState(() {
          _results = [];
          _error = null;
        });
      }
    });
  }

  Future<void> _runSearch({required bool reset}) async {
    final query = _controller.text.trim();
    if (query.isEmpty && !_hasJournalScope) return;

    setState(() {
      if (reset) {
        _isLoading = true;
        _page = 1;
        _error = null;
      } else {
        _isLoadingMore = true;
        _page += 1;
      }
    });

    try {
      final fetched =
          await ref.read(publicationRepositoryProvider).searchPublications(
                query: query,
                filters: _filters,
                page: _page,
              );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _results = fetched;
        } else {
          final existing = _results.map((e) => e.id).toSet();
          _results = [
            ..._results,
            ...fetched.where((e) => !existing.contains(e.id)),
          ];
        }
        _hasMore = fetched.length >= 10;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _openFiltersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        var temp = _filters;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Search Filters & Sort',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Sort by',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: SearchSort.values.map((s) {
                      final label = switch (s) {
                        SearchSort.relevance => 'Relevance',
                        SearchSort.newest => 'Newest',
                        SearchSort.citations => 'Citation count',
                      };
                      return ChoiceChip(
                        label: Text(label),
                        selected: temp.sort == s,
                        onSelected: (_) =>
                            setSheetState(() => temp = temp.copyWith(sort: s)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Open Access Only'),
                    value: temp.openAccessOnly,
                    onChanged: (v) => setSheetState(
                      () => temp = temp.copyWith(openAccessOnly: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Publication Year From',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [null, 2020, 2022, 2024, 2025].map((y) {
                      return ChoiceChip(
                        label: Text(y == null ? 'Any' : '$y+'),
                        selected: temp.yearFrom == y,
                        onSelected: (_) => setSheetState(
                          () => temp = y == null
                              ? temp.copyWith(clearYearFrom: true)
                              : temp.copyWith(yearFrom: y),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() => _filters = const SearchFilters());
                            Navigator.pop(ctx);
                            _runSearch(reset: true);
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            setState(() => _filters = temp);
                            Navigator.pop(ctx);
                            _runSearch(reset: true);
                          },
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarksProvider).map((e) => e.id).toSet();
    final annotations = ref.watch(annotationsProvider);
    final filterCount = _filters.activeFilterCount;

    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 4),
          child: TextField(
            controller: _controller,
            autofocus: widget.initialQuery.isEmpty && !_hasJournalScope,
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: (_) => _runSearch(reset: true),
            decoration: InputDecoration(
              hintText: _hasJournalScope
                  ? 'Search inside ${widget.journalTitle ?? _filters.journal ?? 'journal'}...'
                  : 'Title, author, DOI, journal, QTL...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _controller.clear();
                        if (_hasJournalScope) {
                          _runSearch(reset: true);
                        } else {
                          setState(() => _results = []);
                        }
                      },
                    )
                  : null,
              isDense: true,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            onPressed: _openFiltersSheet,
            icon: Badge(
              isLabelVisible: filterCount > 0,
              label: Text('$filterCount'),
              child: const Icon(Icons.filter_list_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_hasJournalScope)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              child: Row(
                children: [
                  Icon(Icons.menu_book_rounded, size: 16, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${widget.journalTitle ?? _filters.journal ?? 'Journal'} • ISSN ${_filters.journalIssn} • Recent first',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody(bookmarks, annotations)),
        ],
      ),
    );
  }

  Widget _buildBody(Set<String> bookmarks, Map annotations) {
    if (_isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 4,
        itemBuilder: (_, __) => const SkeletonCard(),
      );
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Search error',
        message: _error!,
        actionLabel: 'Retry',
        onAction: () => _runSearch(reset: true),
      );
    }
    if (_controller.text.trim().isEmpty && !_hasJournalScope) {
      return const EmptyState(
        icon: Icons.science_outlined,
        title: 'Search 250M+ scientific works',
        message:
            'Enter a title, author name, journal, DOI (e.g. 10.1038/...), gene, or research keyword.',
      );
    }
    if (_results.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No results found',
        message: 'Try adjusting your keywords or removing active filters.',
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _results.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _results.length) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final pub = _results[index];
        final isRead = annotations[pub.id]?.isRead ?? false;
        final watchedGenes = ref.watch(preferencesProvider).watchedGenes;
        return PaperCard(
          publication: pub,
          isBookmarked: bookmarks.contains(pub.id),
          isRead: isRead,
          watchedGenes: watchedGenes,
          onTap: () {
            ref.read(annotationsProvider.notifier).markRead(pub);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PaperDetailScreen(publication: pub),
              ),
            );
          },
          onBookmarkToggle: () {
            ref.read(bookmarksProvider.notifier).toggle(pub);
          },
          onToggleRead: () {
            final next = !isRead;
            ref.read(annotationsProvider.notifier).markRead(pub, isRead: next);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  next ? 'Marked as read.' : 'Marked as unread.',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          onArchive: () {
            ref.read(archivedProvider.notifier).archive(pub);
            setState(() {
              _results = _results.where((p) => p.id != pub.id).toList();
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Moved to Saved → Archive.'),
                duration: Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }
}
