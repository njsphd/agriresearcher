import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/paper_card.dart';
import '../../core/widgets/skeleton_card.dart';
import '../../domain/repositories/publication_repository.dart';
import '../../providers/app_providers.dart';
import '../onboarding/onboarding_screen.dart';
import '../paper_detail/paper_detail_screen.dart';
import '../search/search_screen.dart';

class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final prefs = ref.watch(preferencesProvider);
    final annotations = ref.watch(annotationsProvider);
    final latestItems = ref.watch(latestFeedProvider).items;
    final unreadCount = latestItems
        .where((p) => !(annotations[p.id]?.isRead ?? false))
        .length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Icon(Icons.eco_rounded, color: scheme.primary, size: 24),
              const SizedBox(width: 8),
              const Text('AgriResearcher'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: prefs.hideReadInFeed
                  ? 'Showing unread only (tap to show all)'
                  : 'Hide already read papers',
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text('$unreadCount'),
                child: Icon(
                  prefs.hideReadInFeed
                      ? Icons.mark_email_unread_rounded
                      : Icons.mark_email_read_outlined,
                  color: prefs.hideReadInFeed ? scheme.primary : null,
                ),
              ),
              onPressed: () {
                ref.read(preferencesProvider.notifier).toggleHideReadInFeed();
              },
            ),
            IconButton(
              tooltip: 'Search publications',
              icon: const Icon(Icons.search_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                );
              },
            ),
            IconButton(
              tooltip: 'Edit research interests',
              icon: const Icon(Icons.tune_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OnboardingScreen(isEditing: true),
                  ),
                );
              },
            ),
          ],
          bottom: TabBar(
            labelColor: scheme.primary,
            indicatorColor: scheme.primary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: const [
              Tab(text: 'Latest'),
              Tab(text: 'Recommended'),
              Tab(text: 'Trending'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _FeedTabView(tab: FeedTab.latest),
            _FeedTabView(tab: FeedTab.recommended),
            _FeedTabView(tab: FeedTab.trending),
          ],
        ),
      ),
    );
  }
}

class _FeedTabView extends ConsumerStatefulWidget {
  const _FeedTabView({required this.tab});

  final FeedTab tab;

  @override
  ConsumerState<_FeedTabView> createState() => _FeedTabViewState();
}

class _FeedTabViewState extends ConsumerState<_FeedTabView>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  static const _quickCropTraits = <String>[
    'Rice',
    'Wheat',
    'Maize',
    'Cotton',
    'Yield',
    'Heterosis',
    'BLB',
    'Blast',
    'BPH',
    'Drought',
    'Salinity',
  ];

  @override
  bool get wantKeepAlive => true;

  NotifierProvider<FeedNotifier, FeedState> get _provider => switch (widget.tab) {
        FeedTab.latest => latestFeedProvider,
        FeedTab.recommended => recommendedFeedProvider,
        FeedTab.trending => trendingFeedProvider,
      };

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 320) {
      ref.read(_provider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final feed = ref.watch(_provider);
    final bookmarks = ref.watch(bookmarksProvider).map((p) => p.id).toSet();
    final annotations = ref.watch(annotationsProvider);
    final prefs = ref.watch(preferencesProvider);

    final visibleItems = prefs.hideReadInFeed
        ? feed.items.where((p) => !(annotations[p.id]?.isRead ?? false)).toList()
        : feed.items;

    if (feed.isLoading && feed.items.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 5,
        itemBuilder: (_, _) => const SkeletonCard(),
      );
    }

    if (feed.error != null && feed.items.isEmpty) {
      return EmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Could not load publications',
        message: feed.error!,
        actionLabel: 'Retry',
        onAction: () => ref.read(_provider.notifier).loadInitial(),
      );
    }

    if (visibleItems.isEmpty) {
      return EmptyState(
        icon: prefs.hideReadInFeed
            ? Icons.done_all_rounded
            : Icons.article_outlined,
        title: prefs.hideReadInFeed
            ? 'All caught up!'
            : 'No matching papers found',
        message: prefs.hideReadInFeed
            ? 'You have read every loaded paper. Tap below to show all papers or pull down to refresh.'
            : 'Try adding broader keywords or refreshing your feed.',
        actionLabel: prefs.hideReadInFeed ? 'Show All' : 'Refresh',
        onAction: () {
          if (prefs.hideReadInFeed) {
            ref.read(preferencesProvider.notifier).toggleHideReadInFeed();
          } else {
            ref.read(_provider.notifier).loadInitial();
          }
        },
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(_provider.notifier).loadInitial(),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        itemCount: visibleItems.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            // Compact crop/trait & active-interests strip
            final chips = [
              ...prefs.customKeywords.take(4),
              ..._quickCropTraits.where(
                (t) => !prefs.customKeywords
                    .any((k) => k.toLowerCase() == t.toLowerCase()),
              ),
            ];
            return SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: chips.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  if (i == chips.length) {
                    return ActionChip(
                      avatar: const Icon(Icons.edit_outlined, size: 14),
                      label: const Text('Interests'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const OnboardingScreen(isEditing: true),
                          ),
                        );
                      },
                    );
                  }
                  return ActionChip(
                    label: Text(chips[i]),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SearchScreen(initialQuery: chips[i]),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          }

          if (index == visibleItems.length + 1) {
            if (feed.isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return const SizedBox(height: 16);
          }

          final pub = visibleItems[index - 1];
          final isSaved = bookmarks.contains(pub.id);
          final isRead = annotations[pub.id]?.isRead ?? false;

          return PaperCard(
            publication: pub,
            isBookmarked: isSaved,
            isRead: isRead,
            watchedGenes: prefs.watchedGenes,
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
              ref.read(_provider.notifier).archivePaper(pub);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Moved to Saved → Archive.'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      ref.read(archivedProvider.notifier).unarchive(pub.id);
                      ref.read(_provider.notifier).loadInitial();
                    },
                  ),
                ),
              );
            },
            onHide: () {
              ref.read(_provider.notifier).archivePaper(pub);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Moved to Saved → Archive.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
