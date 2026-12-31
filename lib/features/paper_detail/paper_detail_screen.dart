import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/citation_formatter.dart';
import '../../domain/models/publication.dart';
import '../../providers/app_providers.dart';
import '../ai_assistant/ai_assistant_sheet.dart';
import 'pdf_viewer_screen.dart';
import 'share_card_dialog.dart';

class PaperDetailScreen extends ConsumerStatefulWidget {
  const PaperDetailScreen({super.key, required this.publication});

  final Publication publication;

  @override
  ConsumerState<PaperDetailScreen> createState() => _PaperDetailScreenState();
}

class _PaperDetailScreenState extends ConsumerState<PaperDetailScreen> {
  static const MethodChannel _ttsChannel = MethodChannel('agriresearcher/tts');
  late Publication _pub = widget.publication;
  List<Publication> _related = const [];
  bool _loadingRelated = true;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _ttsChannel.setMethodCallHandler((call) async {
      if (call.method == 'onDone' && mounted) {
        setState(() => _isSpeaking = false);
      }
    });
    _enrichAndLoadRelated();
  }

  @override
  void dispose() {
    _ttsChannel.invokeMethod<void>('stop').catchError((_) {});
    super.dispose();
  }

  Future<void> _toggleSpeak() async {
    if (_isSpeaking) {
      await _ttsChannel.invokeMethod<void>('stop').catchError((_) {});
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }
    final text = [
      _pub.title,
      if (_pub.journal.isNotEmpty) 'Published in ${_pub.journal}.',
      _pub.abstractText.isNotEmpty
          ? _pub.abstractText
          : 'No abstract is available for this publication.',
    ].join('. ');
    try {
      final ok = await _ttsChannel.invokeMethod<bool>('speak', {'text': text});
      if (!mounted) return;
      if (ok == true) {
        setState(() => _isSpeaking = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Text-to-speech engine is not ready on this device.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Audio playback unavailable on this device.'),
          ),
        );
      }
    }
  }

  Future<void> _enrichAndLoadRelated() async {
    final repo = ref.read(publicationRepositoryProvider);
    final enriched = await repo.enrichPublication(_pub);
    if (!mounted) return;
    setState(() => _pub = enriched);

    final rel = await repo.fetchRelated(_pub);
    if (!mounted) return;
    setState(() {
      _related = rel;
      _loadingRelated = false;
    });
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _copyDoi() {
    final doi = _pub.doi;
    if (doi == null || doi.isEmpty) return;
    Clipboard.setData(ClipboardData(text: doi));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied DOI: $doi')),
    );
  }

  void _showCitationSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        var selected = CitationFormat.apa;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final text = CitationFormatter.format(_pub, selected);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Export Citation',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: CitationFormat.values.map((f) {
                      return ChoiceChip(
                        label: Text(f.label),
                        selected: selected == f,
                        onSelected: (_) =>
                            setSheetState(() => selected = f),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      text,
                      style: const TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: text));
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${selected.label} citation copied.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            SharePlus.instance.share(ShareParams(text: text));
                          },
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text('Share'),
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

  void _showNoteDialog() {
    final ann = ref.read(annotationsProvider.notifier).getFor(_pub.id);
    final noteCtrl = TextEditingController(text: ann.note);
    final tagsCtrl = TextEditingController(text: ann.tags.join(', '));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Personal Note & Tags'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: noteCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Research Note',
                hintText: 'Key takeaway, QTL effect, breeding use...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tagsCtrl,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                hintText: 'rice, Xa23, genomic-selection',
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
              final tags = tagsCtrl.text
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList();
              ref
                  .read(annotationsProvider.notifier)
                  .saveNoteAndTags(_pub.id, noteCtrl.text, tags);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAddToCollectionSheet() {
    final cols = ref.read(collectionsProvider);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        if (cols.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No collections yet. Create one in the Saved tab to organize papers.',
            ),
          );
        }
        return Consumer(
          builder: (ctx, ref, _) {
            final currentCols = ref.watch(collectionsProvider);
            return ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              children: [
                Text(
                  'Add to Collection',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...currentCols.map((c) {
                  final included = c.publicationIds.contains(_pub.id);
                  return CheckboxListTile(
                    value: included,
                    title: Text(c.name),
                    subtitle: Text('${c.publicationIds.length} papers'),
                    onChanged: (_) => ref
                        .read(collectionsProvider.notifier)
                        .togglePaperInCollection(c.id, _pub.id),
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSaved =
        ref.watch(bookmarksProvider).any((p) => p.id == _pub.id);
    final ann = ref.watch(annotationsProvider)[_pub.id];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Publication'),
        actions: [
          IconButton(
            tooltip: isSaved ? 'Remove bookmark' : 'Save paper',
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isSaved ? scheme.primary : null,
            ),
            onPressed: () => ref.read(bookmarksProvider.notifier).toggle(_pub),
          ),
          IconButton(
            tooltip: 'Export citation',
            icon: const Icon(Icons.format_quote_rounded),
            onPressed: _showCitationSheet,
          ),
          IconButton(
            tooltip: 'Share paper',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              final link = _pub.doi != null
                  ? 'https://doi.org/${_pub.doi}'
                  : (_pub.publisherUrl ?? '');
              SharePlus.instance.share(
                ShareParams(text: '${_pub.title}\n${_pub.journal}\n$link'),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          // Journal + OA pill
          Row(
            children: [
              Expanded(
                child: Text(
                  _pub.journal,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (_pub.isOpenAccess)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.openAccessGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Open Access',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.openAccessGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            _pub.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            _pub.authors.isNotEmpty
                ? _pub.authors.join(', ')
                : 'Unknown authors',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          if (_pub.affiliations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _pub.affiliations.join(' • '),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(label: Text(_pub.formattedDate)),
              Chip(label: Text(_pub.publicationType)),
              if (_pub.citationCount > 0)
                Chip(label: Text('${_pub.citationCount} citations')),
              if (_pub.doi != null)
                ActionChip(
                  avatar: const Icon(Icons.copy_rounded, size: 14),
                  label: Text('DOI: ${_pub.doi}'),
                  onPressed: _copyDoi,
                ),
              Chip(label: Text('Source: ${_pub.source}')),
            ],
          ),
          const SizedBox(height: 16),
          // Primary action buttons
          Row(
            children: [
              if (_pub.hasPdf)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PdfViewerScreen(
                            title: _pub.title,
                            pdfUrl: _pub.pdfUrl!,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: const Text('Read PDF'),
                  ),
                ),
              if (_pub.hasPdf) const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => AiAssistantSheet(publication: _pub),
                    );
                  },
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('AI Insights'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _toggleSpeak,
                icon: Icon(
                  _isSpeaking
                      ? Icons.stop_circle_outlined
                      : Icons.volume_up_outlined,
                  size: 18,
                ),
                label: Text(_isSpeaking ? 'Stop Audio' : 'Listen'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => ShareCardDialog(publication: _pub),
                  );
                },
                icon: const Icon(Icons.image_outlined, size: 17),
                label: const Text('Share Card'),
              ),
              if (_pub.publisherUrl != null)
                OutlinedButton.icon(
                  onPressed: () => _openUrl(_pub.publisherUrl!),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Publisher'),
                ),
              OutlinedButton.icon(
                onPressed: _showNoteDialog,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: Text(
                  ann != null && ann.note.isNotEmpty ? 'Edit Note' : 'Add Note',
                ),
              ),
              OutlinedButton.icon(
                onPressed: _showAddToCollectionSheet,
                icon: const Icon(Icons.create_new_folder_outlined, size: 16),
                label: const Text('Collection'),
              ),
            ],
          ),
          if (ann != null && (ann.note.isNotEmpty || ann.tags.isNotEmpty)) ...[
            const SizedBox(height: 16),
            Card(
              color: scheme.primaryContainer.withValues(alpha: 0.3),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Note',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (ann.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(ann.note),
                    ],
                    if (ann.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: ann.tags
                            .map((t) => Chip(label: Text('#$t')))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Abstract',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SelectableText(
            _pub.abstractText.isNotEmpty
                ? _pub.abstractText
                : 'No abstract was returned by the indexing source. Use the Publisher button to read on the official website (paywalls are never bypassed).',
            style: const TextStyle(fontSize: 15, height: 1.55),
          ),
          if (_pub.keywords.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Keywords & Concepts',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _pub.keywords.map((k) => Chip(label: Text(k))).toList(),
            ),
          ],
          if (_pub.references.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'References (${_pub.references.length} preview)',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ..._pub.references.take(10).map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $r',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 24),
          Text(
            'Related Papers',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_loadingRelated)
            const LinearProgressIndicator()
          else if (_related.isEmpty)
            Text(
              'No related papers available right now.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            )
          else
            ..._related.take(5).map(
                  (r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PaperDetailScreen(publication: r),
                          ),
                        );
                      },
                      title: Text(
                        r.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${r.journal} • ${r.formattedDate}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
