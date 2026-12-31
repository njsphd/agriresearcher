import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/disciplines.dart';
import '../../providers/app_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final TextEditingController _keywordController = TextEditingController();
  late final Set<String> _selectedTopics;
  late final Set<String> _selectedKeywords;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(preferencesProvider);
    _selectedTopics = prefs.followedTopics.toSet();
    _selectedKeywords = prefs.customKeywords.toSet();
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  void _addCustomKeyword() {
    final val = _keywordController.text.trim();
    if (val.isEmpty) return;
    setState(() {
      _selectedKeywords.add(val);
      _keywordController.clear();
    });
  }

  Future<void> _saveAndContinue() async {
    await ref.read(preferencesProvider.notifier).completeOnboarding(
          topics: _selectedTopics.isEmpty
              ? ['rice_research', 'genomic_selection']
              : _selectedTopics.toList(),
          keywords: _selectedKeywords.isEmpty
              ? ['Oryza sativa', 'Genomic selection']
              : _selectedKeywords.toList(),
        );
    ref.invalidate(latestFeedProvider);
    ref.invalidate(recommendedFeedProvider);
    ref.invalidate(trendingFeedProvider);
    if (mounted && widget.isEditing) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allKeywords = <String>{
      ...AppDisciplines.onboardingKeywords,
      ..._selectedKeywords,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Research Interests' : AppConstants.appName,
        ),
        actions: [
          if (!widget.isEditing)
            TextButton(
              onPressed: _saveAndContinue,
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          children: [
            Text(
              widget.isEditing
                  ? 'Refine your personalized feed'
                  : 'Personalize your scientific feed',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Select disciplines and research keywords. AgriResearcher uses these to rank live publications from OpenAlex, Europe PMC, Crossref, and PubMed.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 22),
            Text(
              'Agricultural Sciences',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppDisciplines.agricultural.map((d) {
                final selected = _selectedTopics.contains(d.id);
                return FilterChip(
                  label: Text(d.name),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedTopics.add(d.id);
                      } else {
                        _selectedTopics.remove(d.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            Text(
              'General Sciences',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppDisciplines.general.map((d) {
                final selected = _selectedTopics.contains(d.id);
                return FilterChip(
                  label: Text(d.name),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedTopics.add(d.id);
                      } else {
                        _selectedTopics.remove(d.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text(
              'Keywords & Traits',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _keywordController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addCustomKeyword(),
                    decoration: const InputDecoration(
                      hintText: 'Add keyword (e.g. Xa23, submergence)',
                      prefixIcon: Icon(Icons.tag_rounded, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addCustomKeyword,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allKeywords.map((kw) {
                final selected = _selectedKeywords.contains(kw);
                return FilterChip(
                  label: Text(kw),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedKeywords.add(kw);
                      } else {
                        _selectedKeywords.remove(kw);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: FilledButton.icon(
              onPressed: _saveAndContinue,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                widget.isEditing
                    ? 'Save Interests (${_selectedTopics.length + _selectedKeywords.length})'
                    : 'Start Discovering (${_selectedTopics.length + _selectedKeywords.length} selected)',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
