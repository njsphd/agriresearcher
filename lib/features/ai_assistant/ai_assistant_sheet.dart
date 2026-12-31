import 'package:flutter/material.dart';

import '../../domain/models/ai_analysis.dart';
import '../../domain/models/publication.dart';

/// Grounded, extractive research assistant sheet.
/// Never fabricates genes, QTLs, markers, or results: strictly extracts
/// mentions explicitly present in the publication's metadata & abstract.
class AiAssistantSheet extends StatefulWidget {
  const AiAssistantSheet({super.key, required this.publication});

  final Publication publication;

  @override
  State<AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends State<AiAssistantSheet> {
  final TextEditingController _questionCtrl = TextEditingController();
  late final PaperAnalysis _analysis = _analyzeLocally(widget.publication);
  final List<({String q, String a})> _qa = [];

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  PaperAnalysis _analyzeLocally(Publication p) {
    final text = '${p.title}. ${p.abstractText}';
    final lower = text.toLowerCase();
    final sentences = text
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.length > 20)
        .toList();

    final geneRegex = RegExp(
      r'\b(q[A-Z][A-Za-z0-9.\-]{2,}|Xa\d+|Pi[a-z0-9\-]+|Bph\d+|Os[A-Z][A-Za-z0-9]+|Sub1A?|GW\d+|GS\d+|DEP1|IPA1|Gn1a|Saltol|Pup1|Dro1|CRISPR\/?Cas9)\b',
    );
    final markerRegex = RegExp(
      r'\b(SNPs?|SSRs?|InDels?|KASP|CAPS|GBS|DArT|RFLP|AFLP|QTLs?|GWAS)\b',
      caseSensitive: false,
    );
    final statRegex = RegExp(
      r'\b(BLUP|GBLUP|rrBLUP|Bayes[A-Z]?|BGLR|ANOVA|REML|MLM|GLM|PCA|heritability|random forest|neural network|deep learning|cross-validation|FDR|p\s*[<≤=]\s*0\.\d+)\b',
      caseSensitive: false,
    );
    final sampleRegex = RegExp(
      r'\b(\d{2,5}\s+(lines|accessions|genotypes|hybrids|individuals|samples|progenies|varieties|cultivars|RILs|MAGIC|NAM|families))\b',
      caseSensitive: false,
    );

    final genes = geneRegex
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toSet()
        .toList();
    final markers = markerRegex
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toSet()
        .toList();
    final stats = statRegex
        .allMatches(text)
        .map((m) => m.group(0)!)
        .toSet()
        .toList();
    final sampleMatch = sampleRegex.firstMatch(text)?.group(0);

    final findings = sentences
        .where((s) => RegExp(
              r'(showed|revealed|identified|demonstrated|significant|increased|reduced|improved|associated|accuracy)',
              caseSensitive: false,
            ).hasMatch(s))
        .take(3)
        .toList();

    final methodSentence = sentences.firstWhere(
      (s) => RegExp(
        r'(using|evaluated|analyzed|conducted|genotyped|sequenced|performed|trained|model)',
        caseSensitive: false,
      ).hasMatch(s),
      orElse: () => 'Not explicitly detailed in the retrieved abstract.',
    );

    final hasAbstract = p.abstractText.trim().isNotEmpty;

    return PaperAnalysis(
      simpleSummary: hasAbstract
          ? sentences.take(2).join(' ')
          : 'Only metadata was returned by the source for this article. Open the publisher page or PDF for full findings.',
      coreFindings: findings.isNotEmpty
          ? findings
          : const ['No explicit result sentences detected in the retrieved abstract.'],
      genesAndQtls: genes.isNotEmpty
          ? genes
          : const ['None explicitly mentioned in retrieved abstract/title'],
      molecularMarkers: markers.isNotEmpty
          ? markers
          : const ['None explicitly mentioned in retrieved abstract/title'],
      methodology: methodSentence,
      populationAndSample: sampleMatch ??
          'Sample/population size not explicitly stated in the retrieved abstract.',
      statisticalMethods: stats.isNotEmpty
          ? stats
          : const ['Not explicitly stated in the retrieved abstract'],
      majorResults: findings.isNotEmpty
          ? findings
          : const ['Open full text for quantitative results and tables.'],
      limitations: lower.contains('limitation') || lower.contains('however')
          ? sentences.firstWhere(
              (s) =>
                  s.toLowerCase().contains('limitation') ||
                  s.toLowerCase().contains('however'),
              orElse: () =>
                  'No explicit limitation statement found in the abstract.',
            )
          : 'Not explicitly stated in the abstract; verify inside the full paper.',
      breedingApplications: lower.contains('breeding') ||
              lower.contains('selection') ||
              lower.contains('marker-assisted') ||
              lower.contains('cultivar')
          ? 'The abstract explicitly references breeding/selection relevance. Consult the Discussion section for deployment recommendations.'
          : 'Potential breeding applications are not explicitly specified in the abstract (requires full-text review).',
      futureDirections: lower.contains('future') || lower.contains('further')
          ? sentences.firstWhere(
              (s) =>
                  s.toLowerCase().contains('future') ||
                  s.toLowerCase().contains('further'),
              orElse: () => 'Not explicitly stated in the abstract.',
            )
          : 'Not explicitly stated in the abstract.',
      sourceNote:
          'Extractive ground-truth mode: every item above is extracted directly from the publication title and abstract (${p.source}). Connect a Firebase Cloud Function LLM endpoint for deeper full-text synthesis.',
      isLocalExtractive: true,
    );
  }

  void _askQuestion() {
    final q = _questionCtrl.text.trim();
    if (q.isEmpty) return;

    final terms = q
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length > 3)
        .toList();
    final sentences = '${widget.publication.title}. ${widget.publication.abstractText}'
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((s) => s.trim().isNotEmpty)
        .toList();

    final matches = sentences
        .where((s) => terms.any((t) => s.toLowerCase().contains(t)))
        .take(2)
        .toList();

    final answer = matches.isNotEmpty
        ? 'Directly reported in the paper:\n${matches.map((m) => '• $m').join('\n')}'
        : 'Not stated in the retrieved abstract/metadata. To avoid fabrication, open the publisher page or PDF for full-text details.';

    setState(() {
      _qa.add((q: q, a: answer));
      _questionCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = _analysis;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'AI Research Assistant',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      a.sourceNote,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Section(title: 'Plain-language Summary', body: a.simpleSummary),
                  _BulletSection(title: 'Core Findings (Extracted)', items: a.coreFindings),
                  _ChipSection(title: 'Genes & QTLs Mentioned', items: a.genesAndQtls),
                  _ChipSection(title: 'Molecular Markers / Assays', items: a.molecularMarkers),
                  _Section(title: 'Methodology', body: a.methodology),
                  _Section(title: 'Population & Sample Size', body: a.populationAndSample),
                  _ChipSection(title: 'Statistical / ML Methods', items: a.statisticalMethods),
                  _Section(title: 'Limitations', body: a.limitations),
                  _Section(title: 'Breeding Applications', body: a.breedingApplications),
                  _Section(title: 'Future Directions', body: a.futureDirections),
                  if (_qa.isNotEmpty) ...[
                    const Divider(height: 28),
                    Text(
                      'Paper Q&A',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    ..._qa.map(
                      (item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Q: ${item.q}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(item.a),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _questionCtrl,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _askQuestion(),
                        decoration: const InputDecoration(
                          hintText: 'Ask about this paper (grounded in text)...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _askQuestion,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(height: 1.42)),
        ],
      ),
    );
  }
}

class _BulletSection extends StatelessWidget {
  const _BulletSection({required this.title, required this.items});
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          ...items.map(
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $i', style: const TextStyle(height: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipSection extends StatelessWidget {
  const _ChipSection({required this.title, required this.items});
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: items.map((e) => Chip(label: Text(e))).toList(),
          ),
        ],
      ),
    );
  }
}
