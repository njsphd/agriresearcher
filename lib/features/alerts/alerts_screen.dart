import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/empty_state.dart';
import '../../domain/models/library_models.dart';
import '../../providers/app_providers.dart';
import '../search/search_screen.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  bool _checking = false;

  void _showCreateAlertDialog() {
    final queryCtrl = TextEditingController();
    var type = AlertType.keyword;
    var freq = AlertFrequency.daily;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Research Alert'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: queryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alert query',
                  hintText: 'e.g. rice genomic selection, Xa23',
                ),
              ),
              const SizedBox(height: 14),
              const Text('Type', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: AlertType.values.map((t) {
                  return ChoiceChip(
                    label: Text(
                      t.name[0].toUpperCase() + t.name.substring(1),
                    ),
                    selected: type == t,
                    onSelected: (_) => setDialogState(() => type = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'Frequency',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: AlertFrequency.values.map((f) {
                  return ChoiceChip(
                    label: Text(
                      f.name[0].toUpperCase() + f.name.substring(1),
                    ),
                    selected: freq == f,
                    onSelected: (_) => setDialogState(() => freq = f),
                  );
                }).toList(),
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
                ref.read(alertsProvider.notifier).addAlert(
                      query: queryCtrl.text,
                      type: type,
                      frequency: freq,
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkAlertsNow() async {
    final alerts = ref.read(alertsProvider).where((a) => a.enabled).toList();
    if (alerts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an active alert first.')),
      );
      return;
    }
    setState(() => _checking = true);
    var found = 0;
    try {
      final repo = ref.read(publicationRepositoryProvider);
      for (final alert in alerts.take(4)) {
        final results = await repo.searchPublications(
          query: alert.query,
          pageSize: 3,
        );
        if (results.isNotEmpty) {
          final top = results.first;
          await ref.read(notificationsProvider.notifier).pushIfNew(
                AppNotification(
                  id: 'notif_${alert.id}_${top.id}',
                  title: 'New paper for "${alert.query}"',
                  body: '${top.title} (${top.journal})',
                  createdAt: DateTime.now(),
                  publicationId: top.id,
                ),
              );
          found++;
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Checked ${alerts.length} alerts • $found matched.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to check alerts right now.')),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(alertsProvider);
    final notifications = ref.watch(notificationsProvider);
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Alerts'),
          actions: [
            IconButton(
              tooltip: 'Check alerts now',
              onPressed: _checking ? null : _checkAlertsNow,
              icon: _checking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
            ),
            IconButton(
              tooltip: 'New alert',
              icon: const Icon(Icons.add_alert_outlined),
              onPressed: _showCreateAlertDialog,
            ),
          ],
          bottom: TabBar(
            labelColor: scheme.primary,
            indicatorColor: scheme.primary,
            tabs: [
              Tab(text: 'My Alerts (${alerts.length})'),
              Tab(text: 'Inbox (${notifications.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showCreateAlertDialog,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Alert'),
        ),
        body: TabBarView(
          children: [
            // Active alerts tab
            alerts.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const EmptyState(
                        icon: Icons.notifications_active_outlined,
                        title: 'Stay ahead of new research',
                        message:
                            'Set keyword, journal, or author alerts for daily or weekly updates.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Quick Templates',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          'rice genomic selection',
                          'Xa23 BLB resistance',
                          'new QTL discoveries rice',
                          'hybrid prediction maize',
                        ].map((q) {
                          return ActionChip(
                            avatar: const Icon(Icons.add_rounded, size: 16),
                            label: Text(q),
                            onPressed: () =>
                                ref.read(alertsProvider.notifier).addAlert(
                                      query: q,
                                      type: AlertType.keyword,
                                      frequency: AlertFrequency.daily,
                                    ),
                          );
                        }).toList(),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: alerts.length,
                    itemBuilder: (context, i) {
                      final a = alerts[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    SearchScreen(initialQuery: a.query),
                              ),
                            );
                          },
                          leading: Switch(
                            value: a.enabled,
                            onChanged: (_) => ref
                                .read(alertsProvider.notifier)
                                .toggleEnabled(a.id),
                          ),
                          title: Text(
                            a.query,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${a.type.name.toUpperCase()} • ${a.frequency.name.toUpperCase()}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => ref
                                .read(alertsProvider.notifier)
                                .delete(a.id),
                          ),
                        ),
                      );
                    },
                  ),

            // Notification inbox
            notifications.isEmpty
                ? const EmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No alerts yet',
                    message:
                        'Tap the sync icon above to check your active alerts against live OpenAlex and Europe PMC feeds.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length,
                    itemBuilder: (context, i) {
                      final n = notifications[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            n.isRead
                                ? Icons.mark_email_read_outlined
                                : Icons.mark_email_unread_rounded,
                            color: n.isRead ? null : scheme.primary,
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(n.body),
                          onTap: () => ref
                              .read(notificationsProvider.notifier)
                              .markRead(n.id),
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
