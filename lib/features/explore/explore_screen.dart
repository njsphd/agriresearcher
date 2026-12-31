import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/disciplines.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/journal_cover.dart';
import '../../domain/repositories/publication_repository.dart';
import '../../providers/app_providers.dart';
import '../search/search_screen.dart';
import 'fav_journals_feed_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController =
      TabController(length: 4, vsync: this)..addListener(_onTabChanged);
  String _selectedJournalSubject = 'All';

  static const _coverPalettes = <List<int>>[
    [0xFF0B6E5C, 0xFF1EA886],
    [0xFF1E3A8A, 0xFF3B82F6],
    [0xFF7F1D1D, 0xFFDC2626],
    [0xFF3B0764, 0xFF7E22CE],
    [0xFF14532D, 0xFF16A34A],
    [0xFF78350F, 0xFFD97706],
  ];

  static const Color _favStarColor = Color(0xFFF59E0B);

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  String get _fabLabel => switch (_tabController.index) {
        0 => 'Add Subject',
        1 => 'Add Journal',
        2 => 'Add Journal',
        _ => 'Add Researcher',
      };

  void _onFabPressed() {
    switch (_tabController.index) {
      case 0:
        _showAddSubjectDialog();
      case 1:
        _showAddJournalDialog(defaultFavorite: true);
      case 2:
        _showAddJournalDialog();
      default:
        _showAddResearcherDialog();
    }
  }

  void _showAddSubjectDialog() {
    final nameCtrl = TextEditingController();
    final queryCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var group = 'Agricultural Sciences';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add New Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name *',
                    hintText: 'e.g. Millet breeding',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Group'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Agricultural Sciences',
                      child: Text('Agricultural Sciences'),
                    ),
                    DropdownMenuItem(
                      value: 'General Sciences',
                      child: Text('General Sciences'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => group = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: queryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Search Keywords (optional)',
                    hintText: 'e.g. Eleusine coracana finger millet',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Short Description (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                ref.read(preferencesProvider.notifier).addCustomSubject(
                      name: name,
                      group: group,
                      query: queryCtrl.text,
                      description: descCtrl.text,
                    );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added & followed "$name"')),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddJournalDialog({bool defaultFavorite = false}) {
    final nameCtrl = TextEditingController();
    final issnCtrl = TextEditingController();
    final publisherCtrl = TextEditingController();
    final subjects = AppDisciplines.journalSubjects
        .where((s) => s != 'All')
        .toList();
    var discipline = subjects.first;
    var isOpenAccess = false;
    var markFavorite = defaultFavorite;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add New Journal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Journal Name *',
                    hintText: 'e.g. Electronic Journal of Plant Breeding',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: issnCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ISSN (optional, recommended)',
                    hintText: 'e.g. 0975-928X',
                    helperText: 'Used for exact journal-only articles',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: publisherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Publisher (optional)',
                    hintText: 'e.g. ISPB / Springer / Wiley',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: discipline,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: subjects
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => discipline = v);
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Open Access'),
                  value: isOpenAccess,
                  onChanged: (v) => setDialogState(() => isOpenAccess = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Add to Fav. Journals'),
                  secondary: const Icon(
                    Icons.star_rounded,
                    color: _favStarColor,
                  ),
                  value: markFavorite,
                  onChanged: (v) => setDialogState(() => markFavorite = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                ref.read(preferencesProvider.notifier).addCustomJournal(
                      name: name,
                      discipline: discipline,
                      publisher: publisherCtrl.text,
                      issn: issnCtrl.text,
                      isOpenAccess: isOpenAccess,
                      markFavorite: markFavorite,
                    );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      markFavorite
                          ? 'Added "$name" to Fav. Journals'
                          : 'Added & followed "$name"',
                    ),
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddResearcherDialog() {
    final nameCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Researcher'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Researcher Full Name *',
            hintText: 'e.g. M. S. Swaminathan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              ref.read(preferencesProvider.notifier).addCustomResearcher(name);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Added & followed "$name"')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  JournalSuggestion _customMapToJournal(Map<String, String> m, int idx) {
    final name = m['name'] ?? 'Custom Journal';
    final pub = m['publisher'] ?? 'Custom Journal';
    final palette = _coverPalettes[idx % _coverPalettes.length];
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final coverTitle = words.length <= 3
        ? words.join('\n')
        : '${words.take(2).join(' ')}\n${words.skip(2).take(2).join(' ')}';
    return JournalSuggestion(
      id: m['id'] ?? 'custom_$idx',
      name: name,
      coverTitle: coverTitle,
      publisher: pub,
      publisherShort: pub.length > 12 ? pub.substring(0, 12) : pub,
      issn: m['issn'] ?? '',
      discipline: m['discipline'] ?? 'Seed, Soil & General Agri',
      coverColor: palette[0],
      accentColor: palette[1],
      isOpenAccess: m['isOpenAccess'] == 'true',
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesProvider);
    final scheme = Theme.of(context).colorScheme;

    final customAgri = prefs.customSubjects
        .where((s) => (s['group'] ?? 'Agricultural Sciences') == 'Agricultural Sciences')
        .map(
          (s) => DisciplineCategory(
            id: s['id'] ?? '',
            name: s['name'] ?? '',
            group: 'Agricultural Sciences',
            query: s['query'] ?? s['name'] ?? '',
            description: s['description'] ?? 'Custom research topic.',
          ),
        )
        .toList();

    final customGeneral = prefs.customSubjects
        .where((s) => s['group'] == 'General Sciences')
        .map(
          (s) => DisciplineCategory(
            id: s['id'] ?? '',
            name: s['name'] ?? '',
            group: 'General Sciences',
            query: s['query'] ?? s['name'] ?? '',
            description: s['description'] ?? 'Custom research topic.',
          ),
        )
        .toList();

    final allResearchers = [
      ...prefs.customResearchers,
      ...AppDisciplines.featuredResearchers.where(
        (r) => !prefs.customResearchers
            .any((c) => c.toLowerCase() == r.toLowerCase()),
      ),
    ];

    final customJournalIds =
        prefs.customJournals.map((m) => m['id'] ?? '').toSet();
    final customJournals = <JournalSuggestion>[
      for (var i = 0; i < prefs.customJournals.length; i++)
        _customMapToJournal(prefs.customJournals[i], i),
    ];
    final allJournals = [...customJournals, ...AppDisciplines.featuredJournals];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore'),
        actions: [
          IconButton(
            tooltip: 'Add new',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _onFabPressed,
          ),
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
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: scheme.primary,
          indicatorColor: scheme.primary,
          tabs: const [
            Tab(text: 'Subjects'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, size: 17, color: _favStarColor),
                  SizedBox(width: 4),
                  Text('Fav. Journals'),
                ],
              ),
            ),
            Tab(text: 'Journals'),
            Tab(text: 'Researchers'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onFabPressed,
        icon: const Icon(Icons.add_rounded),
        label: Text(_fabLabel),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Subjects tab
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
            children: [
              Text(
                'Agricultural Sciences',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ...customAgri.map(
                (d) => _DisciplineTile(
                  category: d,
                  isFollowed: prefs.followedTopics.contains(d.id),
                  isCustom: true,
                  onFollowToggle: () =>
                      ref.read(preferencesProvider.notifier).toggleTopic(d.id),
                  onDelete: () => ref
                      .read(preferencesProvider.notifier)
                      .removeCustomSubject(d.id),
                ),
              ),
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
              ...customGeneral.map(
                (d) => _DisciplineTile(
                  category: d,
                  isFollowed: prefs.followedTopics.contains(d.id),
                  isCustom: true,
                  onFollowToggle: () =>
                      ref.read(preferencesProvider.notifier).toggleTopic(d.id),
                  onDelete: () => ref
                      .read(preferencesProvider.notifier)
                      .removeCustomSubject(d.id),
                ),
              ),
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

          // 2. Fav. Journals tab
          _buildFavJournalsTab(
            context,
            allJournals,
            prefs.followedJournals,
            prefs.favoriteJournals,
            customJournalIds,
            scheme,
          ),

          // 3. Journals tab — Subject-wise with cover pages + custom journals
          _buildJournalsTab(
            context,
            allJournals,
            prefs.followedJournals,
            prefs.favoriteJournals,
            customJournalIds,
            scheme,
          ),

          // 4. Researchers tab — custom + featured
          ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
            itemCount: allResearchers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final author = allResearchers[index];
              final isCustom = prefs.customResearchers.contains(author);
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
                      author.substring(0, 1).toUpperCase(),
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
                  subtitle: Text(
                    isCustom
                        ? 'Custom researcher • Tap for papers'
                        : 'Tap to browse latest publications',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isCustom)
                        IconButton(
                          tooltip: 'Remove researcher',
                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
                          onPressed: () => ref
                              .read(preferencesProvider.notifier)
                              .removeCustomResearcher(author),
                        ),
                      FilledButton.tonal(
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
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFavJournalsTab(
    BuildContext context,
    List<JournalSuggestion> allJournals,
    List<String> followedJournals,
    List<String> favoriteJournals,
    Set<String> customJournalIds,
    ColorScheme scheme,
  ) {
    final favItems = allJournals
        .where((j) => favoriteJournals.contains(j.name))
        .toList();

    if (favItems.isEmpty) {
      return EmptyState(
        icon: Icons.star_outline_rounded,
        title: 'No favorite journals yet',
        message:
            'Tap the star icon on any important journal in the Journals tab to pin it here for quick access.',
        actionLabel: 'Browse Journals',
        onAction: () => _tabController.animateTo(2),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
      itemCount: favItems.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FavJournalsFeedScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.dynamic_feed_rounded, size: 18),
              label: Text(
                'View All Fav. Journals Feed (${favItems.length})',
              ),
            ),
          );
        }
        final j = favItems[index - 1];
        return _buildJournalCard(
          context,
          j,
          followed: followedJournals.contains(j.name),
          isFavorite: true,
          isCustom: customJournalIds.contains(j.id),
          scheme: scheme,
        );
      },
    );
  }

  Widget _buildJournalsTab(
    BuildContext context,
    List<JournalSuggestion> allJournals,
    List<String> followedJournals,
    List<String> favoriteJournals,
    Set<String> customJournalIds,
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
            children: displayedSubjects.map((subj) {
              final items = allJournals
                  .where((j) => j.discipline == subj)
                  .toList();
              if (items.isEmpty) return const SizedBox.shrink();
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
                  ...items.map(
                    (j) => _buildJournalCard(
                      context,
                      j,
                      followed: followedJournals.contains(j.name),
                      isFavorite: favoriteJournals.contains(j.name),
                      isCustom: customJournalIds.contains(j.id),
                      scheme: scheme,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildJournalCard(
    BuildContext context,
    JournalSuggestion j, {
    required bool followed,
    required bool isFavorite,
    required bool isCustom,
    required ColorScheme scheme,
  }) {
    final hasIssn = j.issn.trim().isNotEmpty;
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
                    : (hasIssn ? '' : j.name),
                journalTitle: j.name,
                initialFilters: SearchFilters(
                  journal: j.name,
                  journalIssn: hasIssn ? j.issn : null,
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
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hasIssn)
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
                              color: scheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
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
                              borderRadius: BorderRadius.circular(8),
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
              const SizedBox(width: 6),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: isFavorite
                            ? 'Remove from Fav. Journals'
                            : 'Add to Fav. Journals',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          isFavorite
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: isFavorite
                              ? _favStarColor
                              : scheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          ref
                              .read(preferencesProvider.notifier)
                              .toggleFavoriteJournal(j.name);
                        },
                      ),
                      if (isCustom)
                        IconButton(
                          tooltip: 'Remove journal',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          onPressed: () => ref
                              .read(preferencesProvider.notifier)
                              .removeCustomJournal(j.id, j.name),
                        ),
                    ],
                  ),
                  FilledButton.tonal(
                    onPressed: () {
                      ref
                          .read(preferencesProvider.notifier)
                          .toggleJournal(j.name);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: followed ? scheme.primary : null,
                      foregroundColor: followed ? scheme.onPrimary : null,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(followed ? 'Following' : 'Follow'),
                  ),
                ],
              ),
            ],
          ),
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
    this.isCustom = false,
    this.onDelete,
  });

  final DisciplineCategory category;
  final bool isFollowed;
  final VoidCallback onFollowToggle;
  final bool isCustom;
  final VoidCallback? onDelete;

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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCustom && onDelete != null)
              IconButton(
                tooltip: 'Remove subject',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onDelete,
              ),
            IconButton(
              tooltip: isFollowed ? 'Unfollow topic' : 'Follow topic',
              icon: Icon(
                isFollowed
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                color: isFollowed ? scheme.primary : scheme.onSurfaceVariant,
              ),
              onPressed: onFollowToggle,
            ),
          ],
        ),
      ),
    );
  }
}
