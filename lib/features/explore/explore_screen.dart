import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/disciplines.dart';
import '../../providers/app_providers.dart';
import '../search/search_screen.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Explore'),
          actions: [
            IconButton(
              tooltip: 'Search all publications',
              icon: const Icon(Icons.search_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                );
              },
            ),
          ],
          bottom: TabBar(
            labelColor: scheme.primary,
            indicatorColor: scheme.primary,
            tabs: const [
              Tab(text: 'Subjects'),
              Tab(text: 'Journals'),
              Tab(text: 'Researchers'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Subjects tab
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Agricultural Sciences',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ...AppDisciplines.agricultural.map(
                  (d) => _DisciplineTile(
                    category: d,
                    isFollowed: prefs.followedTopics.contains(d.id),
                    onFollowToggle: () =>
                        ref.read(preferencesProvider.notifier).toggleTopic(d.id),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'General Sciences',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ...AppDisciplines.general.map(
                  (d) => _DisciplineTile(
                    category: d,
                    isFollowed: prefs.followedTopics.contains(d.id),
                    onFollowToggle: () =>
                        ref.read(preferencesProvider.notifier).toggleTopic(d.id),
                  ),
                ),
              ],
            ),

            // Journals tab
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: AppDisciplines.featuredJournals.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final j = AppDisciplines.featuredJournals[index];
                final followed = prefs.followedJournals.contains(j.name);
                return Card(
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SearchScreen(initialQuery: j.name),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: scheme.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      j.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${j.publisher} • ISSN ${j.issn}'),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        ref
                            .read(preferencesProvider.notifier)
                            .toggleJournal(j.name);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: followed ? scheme.primary : null,
                        foregroundColor: followed ? scheme.onPrimary : null,
                      ),
                      child: Text(followed ? 'Following' : 'Follow'),
                    ),
                  ),
                );
              },
            ),

            // Researchers tab
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: AppDisciplines.featuredResearchers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final author = AppDisciplines.featuredResearchers[index];
                final followed = prefs.followedAuthors.contains(author);
                return Card(
                  child: ListTile(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SearchScreen(initialQuery: author),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: scheme.secondaryContainer,
                      child: Text(
                        author.substring(0, 1),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    title: Text(
                      author,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Tap to browse latest publications'),
                    trailing: FilledButton.tonal(
                      onPressed: () {
                        ref
                            .read(preferencesProvider.notifier)
                            .toggleAuthor(author);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: followed ? scheme.primary : null,
                        foregroundColor: followed ? scheme.onPrimary : null,
                      ),
                      child: Text(followed ? 'Following' : 'Follow'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DisciplineTile extends StatelessWidget {
  const _DisciplineTile({
    required this.category,
    required this.isFollowed,
    required this.onFollowToggle,
  });

  final DisciplineCategory category;
  final bool isFollowed;
  final VoidCallback onFollowToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SearchScreen(initialQuery: category.query),
            ),
          );
        },
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          category.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: isFollowed ? 'Unfollow topic' : 'Follow topic',
          icon: Icon(
            isFollowed
                ? Icons.check_circle_rounded
                : Icons.add_circle_outline_rounded,
            color: isFollowed ? scheme.primary : scheme.onSurfaceVariant,
          ),
          onPressed: onFollowToggle,
        ),
      ),
    );
  }
}
