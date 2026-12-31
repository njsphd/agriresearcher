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

    if (feed.isLoading && feed.items.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 5,
        itemBuilder: (_, __) => const SkeletonCard(),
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

    if (feed.items.isEmpty) {
      return EmptyState(
        icon: Icons.article_outlined,
        title: 'No matching papers found',
        message: 'Try adding broader keywords or refreshing your feed.',
        actionLabel: 'Refresh',
        onAction: () => ref.read(_provider.notifier).loadInitial(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(_provider.notifier).loadInitial(),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        itemCount: feed.items.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            // Compact active-interests strip
            final chips = prefs.customKeywords.take(5).toList();
            return SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: chips.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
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

          if (index == feed.items.length + 1) {
            if (feed.isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return const SizedBox(height: 16);
          }

          final pub = feed.items[index - 1];
          final isSaved = bookmarks.contains(pub.id);
          final isRead = annotations[pub.id]?.isRead ?? false;

          return PaperCard(
            publication: pub,
            isBookmarked: isSaved,
            isRead: isRead,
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
              ref.read(_provider.notifier).hidePaper(pub.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Publication archived from your feed.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            onHide: () {
              ref.read(_provider.notifier).hidePaper(pub.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Publication archived from your feed.'),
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
