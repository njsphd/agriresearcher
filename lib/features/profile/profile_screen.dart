import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/update_checker.dart';
import '../../providers/app_providers.dart';
import '../auth/auth_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../paper_detail/pdf_viewer_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  ({int count, int bytes}) _pdfCache = (count: 0, bytes: 0);

  @override
  void initState() {
    super.initState();
    _refreshPdfCache();
  }

  Future<void> _refreshPdfCache() async {
    final stats = await PdfViewerScreen.cacheStats();
    if (mounted) setState(() => _pdfCache = stats);
  }

  Future<void> _clearPdfCache() async {
    await PdfViewerScreen.clearCache();
    await _refreshPdfCache();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline PDF cache cleared.')),
      );
    }
  }

  void _showGeneWatchlistDialog() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final genes = ref.watch(preferencesProvider).watchedGenes;
          return AlertDialog(
            title: const Text('Gene / QTL Watchlist'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Papers mentioning these genes, QTLs, or markers are automatically highlighted with biotech badges in your feed.',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(
                            hintText: 'Add gene (e.g. Xa21, qDTY1.1)',
                            isDense: true,
                          ),
                          onSubmitted: (v) {
                            ref
                                .read(preferencesProvider.notifier)
                                .toggleWatchedGene(v);
                            ctrl.clear();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () {
                          ref
                              .read(preferencesProvider.notifier)
                              .toggleWatchedGene(ctrl.text);
                          ctrl.clear();
                        },
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: genes.map((g) {
                      return InputChip(
                        avatar: const Icon(Icons.biotech_rounded, size: 14),
                        label: Text(g),
                        onDeleted: () => ref
                            .read(preferencesProvider.notifier)
                            .toggleWatchedGene(g),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Checking GitHub for updates...'),
        duration: Duration(seconds: 2),
      ),
    );
    try {
      final info = await UpdateChecker.checkForUpdates();
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(info.hasUpdate ? 'Update Available' : 'You’re Up to Date'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.hasUpdate
                    ? 'Version ${info.latestVersion} is available (installed: ${info.currentVersion}).'
                    : 'AgriResearcher v${info.currentVersion} is the latest release on GitHub.',
              ),
              if (info.hasUpdate && info.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  info.releaseNotes,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            if (info.hasUpdate)
              FilledButton.icon(
                onPressed: () {
                  final target = info.apkDownloadUrl ?? info.releaseUrl;
                  launchUrl(
                    Uri.parse(target),
                    mode: LaunchMode.externalApplication,
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Download'),
              ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not check updates: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  void _editProfileDialog(BuildContext context, WidgetRef ref) {
    final profile = ref.read(userProfileProvider);
    final nameCtrl = TextEditingController(text: profile.displayName);
    final instCtrl = TextEditingController(text: profile.institution);
    final discCtrl = TextEditingController(text: profile.discipline);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: instCtrl,
              decoration: const InputDecoration(labelText: 'Institution'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: discCtrl,
              decoration:
                  const InputDecoration(labelText: 'Research Discipline'),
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
              ref.read(userProfileProvider.notifier).updateProfile(
                    profile.copyWith(
                      displayName: nameCtrl.text.trim(),
                      institution: instCtrl.text.trim(),
                      discipline: discCtrl.text.trim(),
                    ),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final prefs = ref.watch(preferencesProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final history = ref.watch(readingHistoryProvider);
    final archived = ref.watch(archivedProvider);
    final lastSync = ref.watch(publicationRepositoryProvider).lastSyncTime;
    final scheme = Theme.of(context).colorScheme;

    // Weekly reading summary metrics
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final readThisWeek = history
        .where((p) => (p.fetchedAt ?? DateTime(2000)).isAfter(weekAgo))
        .toList();
    final journalCounts = <String, int>{};
    for (final p in history) {
      if (p.journal.isNotEmpty) {
        journalCounts[p.journal] = (journalCounts[p.journal] ?? 0) + 1;
      }
    }
    final topJournals = journalCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final pdfMb = (_pdfCache.bytes / (1024 * 1024)).toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editProfileDialog(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.person_rounded,
                      size: 32,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.displayName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.email,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${profile.institution} • ${profile.discipline}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Stats row
          Row(
            children: [
              _StatCard(label: 'Saved', value: '${bookmarks.length}'),
              const SizedBox(width: 8),
              _StatCard(label: 'Read', value: '${history.length}'),
              const SizedBox(width: 8),
              _StatCard(label: 'Archived', value: '${archived.length}'),
              const SizedBox(width: 8),
              _StatCard(
                label: 'Fav. J.',
                value: '${prefs.favoriteJournals.length}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Weekly Reading Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.insights_rounded, color: scheme.primary, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Weekly Reading Summary',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Papers opened in the last 7 days: ${readThisWeek.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    topJournals.isNotEmpty
                        ? 'Top journals read: ${topJournals.take(3).map((e) => '${e.key} (${e.value})').join(', ')}'
                        : 'Open papers from Discover or Explore to build your reading profile.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode'),
                  value: prefs.darkMode,
                  onChanged: (_) =>
                      ref.read(preferencesProvider.notifier).toggleDarkMode(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.biotech_rounded),
                  title: const Text('Gene / QTL / Marker Watchlist'),
                  subtitle: Text(
                    '${prefs.watchedGenes.length} watched (${prefs.watchedGenes.take(4).join(', ')})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showGeneWatchlistDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('Research Interests & Keywords'),
                  subtitle: Text(
                    '${prefs.followedTopics.length} topics, ${prefs.customKeywords.length} keywords',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const OnboardingScreen(isEditing: true),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.offline_pin_outlined),
                  title: const Text('Offline PDF Cache'),
                  subtitle: Text('${_pdfCache.count} PDFs cached ($pdfMb MB)'),
                  trailing: _pdfCache.count > 0
                      ? TextButton(
                          onPressed: _clearPdfCache,
                          child: const Text('Clear'),
                        )
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('Check for Updates'),
                  subtitle: Text('Current version v${AppConstants.appVersion}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _checkForUpdates(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: Text(
                    profile.isGuest
                        ? 'Sign In / Cloud Sync'
                        : 'Account Connected',
                  ),
                  subtitle: Text(
                    profile.isGuest
                        ? 'Optional Firebase Auth for cross-device sync'
                        : 'Signed in as ${profile.email}',
                  ),
                  trailing: profile.isGuest
                      ? const Icon(Icons.chevron_right_rounded)
                      : TextButton(
                          onPressed: () =>
                              ref.read(userProfileProvider.notifier).signOut(),
                          child: const Text('Sign Out'),
                        ),
                  onTap: profile.isGuest
                      ? () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AuthScreen(),
                            ),
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // About & Creator Attribution (per app-creator-attribution skill)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About ${AppConstants.appName}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${AppConstants.appTagline}\nVersion ${AppConstants.appVersion}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Live publication metadata powered by OpenAlex, Europe PMC, Crossref, and PubMed. Paywalls are never bypassed.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (lastSync != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Last feed sync: ${lastSync.toLocal().toString().substring(0, 16)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Divider(height: 22),
                  Center(
                    child: Text(
                      AppConstants.creatorAttribution,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
