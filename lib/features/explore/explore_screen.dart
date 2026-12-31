import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/disciplines.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/journal_cover.dart';
import '../../domain/repositories/publication_repository.dart';
import '../../providers/app_providers.dart';
import '../search/search_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _selectedJournalSubject = 'All';

  @override
  Widget build(BuildContext context) {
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

            // Journals tab — Subject-wise with cover pages
            _buildJournalsTab(context, prefs.followedJournals, scheme),

            // Researchers tab
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: AppDisciplines.featuredResearchers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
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

  Widget _buildJournalsTab(
    BuildContext context,
    List<String> followedJournals,
    ColorScheme scheme,
  ) {
    final subjects = AppDisciplines.journalSubjects;
    final displayedSubjects = _selectedJournalSubject == 'All'
        ? subjects.where((s) => s != 'All').toList()
        : [_selectedJournalSubject];

    return Column(
      children: [
        // Subject filter strip
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: subjects.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final subj = subjects[i];
              final selected = _selectedJournalSubject == subj;
              return ChoiceChip(
                label: Text(subj),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _selectedJournalSubject = subj),
              );
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: displayedSubjects.map((subj) {
              final items = AppDisciplines.featuredJournals
                  .where((j) => j.discipline == subj)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 12, 2, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            subj,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          '${items.length} journals',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...items.map((j) {
                    final followed = followedJournals.contains(j.name);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SearchScreen(
                                initialQuery: j.isAgriSection
                                    ? 'agriculture OR crop OR plant OR rice OR wheat OR maize OR breeding OR genetics'
                                    : '',
                                journalTitle: j.name,
                                initialFilters: SearchFilters(
                                  journal: j.name,
                                  journalIssn: j.issn,
                                  sort: SearchSort.newest,
                                ),
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              JournalCover(journal: j),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      j.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      j.publisher,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          'ISSN ${j.issn}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                        if (j.isAgriSection)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.primary
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Agri section',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: scheme.primary,
                                              ),
                                            ),
                                          ),
                                        if (j.isOpenAccess)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.openAccessGreen
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Text(
                                              'Open Access',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.openAccessGreen,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed: () {
                                  ref
                                      .read(preferencesProvider.notifier)
                                      .toggleJournal(j.name);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      followed ? scheme.primary : null,
                                  foregroundColor:
                                      followed ? scheme.onPrimary : null,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: Text(followed ? 'Following' : 'Follow'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            }).toList(),
          ),
        ),
      ],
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
