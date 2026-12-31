import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/local_storage_service.dart';
import '../data/remote/firebase_service.dart';
import '../data/repositories/publication_repository_impl.dart';
import '../domain/models/library_models.dart';
import '../domain/models/publication.dart';
import '../domain/models/user_profile.dart';
import '../domain/repositories/publication_repository.dart';

final localStorageProvider = Provider<LocalStorageService>((ref) {
  throw UnimplementedError('LocalStorageService must be overridden in main()');
});

final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  throw UnimplementedError('FirebaseService must be overridden in main()');
});

final publicationRepositoryProvider = Provider<PublicationRepository>((ref) {
  final storage = ref.watch(localStorageProvider);
  return PublicationRepositoryImpl(storage: storage);
});

// User profile
class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final fb = ref.watch(firebaseServiceProvider).currentUser;
    if (fb != null) return fb;
    return ref.watch(localStorageProvider).getProfile();
  }

  Future<void> updateProfile(UserProfile profile) async {
    state = profile;
    await ref.read(localStorageProvider).saveProfile(profile);
    await ref.read(firebaseServiceProvider).syncUserProfile(profile);
  }

  Future<void> signOut() async {
    await ref.read(firebaseServiceProvider).signOut();
    state = UserProfile.guest;
    await ref.read(localStorageProvider).saveProfile(UserProfile.guest);
  }
}

final userProfileProvider =
    NotifierProvider<UserProfileNotifier, UserProfile>(UserProfileNotifier.new);

// Research preferences (theme, onboarding, interests, followed journals/authors)
class PreferencesNotifier extends Notifier<ResearchPreferences> {
  @override
  ResearchPreferences build() {
    return ref.watch(localStorageProvider).getPreferences();
  }

  Future<void> _save(ResearchPreferences next) async {
    state = next;
    await ref.read(localStorageProvider).savePreferences(next);
    final uid = ref.read(userProfileProvider).uid;
    await ref.read(firebaseServiceProvider).syncPreferences(uid, next);
  }

  Future<void> completeOnboarding({
    required List<String> topics,
    required List<String> keywords,
  }) async {
    await _save(state.copyWith(
      onboardingComplete: true,
      followedTopics: topics,
      customKeywords: keywords,
    ));
  }

  Future<void> toggleDarkMode() async {
    await _save(state.copyWith(darkMode: !state.darkMode));
  }

  Future<void> toggleHideReadInFeed() async {
    await _save(state.copyWith(hideReadInFeed: !state.hideReadInFeed));
  }

  Future<void> toggleWatchedGene(String gene) async {
    final trimmed = gene.trim();
    if (trimmed.isEmpty) return;
    final next = List<String>.from(state.watchedGenes);
    if (next.any((g) => g.toLowerCase() == trimmed.toLowerCase())) {
      next.removeWhere((g) => g.toLowerCase() == trimmed.toLowerCase());
    } else {
      next.add(trimmed);
    }
    await _save(state.copyWith(watchedGenes: next));
  }

  Future<void> toggleTopic(String topicId) async {
    final next = List<String>.from(state.followedTopics);
    if (next.contains(topicId)) {
      next.remove(topicId);
    } else {
      next.add(topicId);
    }
    await _save(state.copyWith(followedTopics: next));
  }

  Future<void> toggleKeyword(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;
    final next = List<String>.from(state.customKeywords);
    if (next.any((k) => k.toLowerCase() == trimmed.toLowerCase())) {
      next.removeWhere((k) => k.toLowerCase() == trimmed.toLowerCase());
    } else {
      next.add(trimmed);
    }
    await _save(state.copyWith(customKeywords: next));
  }

  Future<void> toggleJournal(String journalName) async {
    final next = List<String>.from(state.followedJournals);
    if (next.contains(journalName)) {
      next.remove(journalName);
    } else {
      next.add(journalName);
    }
    await _save(state.copyWith(followedJournals: next));
  }

  Future<void> toggleFavoriteJournal(String journalName) async {
    final next = List<String>.from(state.favoriteJournals);
    if (next.contains(journalName)) {
      next.remove(journalName);
    } else {
      next.add(journalName);
    }
    await _save(state.copyWith(favoriteJournals: next));
  }

  Future<void> toggleAuthor(String authorName) async {
    final trimmed = authorName.trim();
    if (trimmed.isEmpty) return;
    final next = List<String>.from(state.followedAuthors);
    if (next.contains(trimmed)) {
      next.remove(trimmed);
    } else {
      next.add(trimmed);
    }
    await _save(state.copyWith(followedAuthors: next));
  }

  Future<void> addCustomSubject({
    required String name,
    required String group,
    String query = '',
    String description = '',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = 'custom_subj_${trimmed.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final nextSubjects = List<Map<String, String>>.from(state.customSubjects)
      ..removeWhere((s) => s['id'] == id)
      ..add({
        'id': id,
        'name': trimmed,
        'group': group,
        'query': query.trim().isEmpty ? trimmed : query.trim(),
        'description': description.trim().isEmpty
            ? 'Custom research topic added by you.'
            : description.trim(),
      });
    final nextTopics = List<String>.from(state.followedTopics);
    if (!nextTopics.contains(id)) nextTopics.add(id);
    await _save(state.copyWith(
      customSubjects: nextSubjects,
      followedTopics: nextTopics,
    ));
  }

  Future<void> removeCustomSubject(String id) async {
    final nextSubjects = List<Map<String, String>>.from(state.customSubjects)
      ..removeWhere((s) => s['id'] == id);
    final nextTopics = List<String>.from(state.followedTopics)..remove(id);
    await _save(state.copyWith(
      customSubjects: nextSubjects,
      followedTopics: nextTopics,
    ));
  }

  Future<void> addCustomJournal({
    required String name,
    required String discipline,
    String publisher = '',
    String issn = '',
    bool isOpenAccess = false,
    bool markFavorite = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = 'custom_jrn_${DateTime.now().millisecondsSinceEpoch}';
    final nextJournals = List<Map<String, String>>.from(state.customJournals)
      ..add({
        'id': id,
        'name': trimmed,
        'publisher': publisher.trim().isEmpty ? 'Custom Journal' : publisher.trim(),
        'issn': issn.trim(),
        'discipline': discipline,
        'isOpenAccess': isOpenAccess ? 'true' : 'false',
      });
    final nextFollowed = List<String>.from(state.followedJournals);
    if (!nextFollowed.contains(trimmed)) nextFollowed.add(trimmed);
    final nextFavorites = List<String>.from(state.favoriteJournals);
    if (markFavorite && !nextFavorites.contains(trimmed)) {
      nextFavorites.add(trimmed);
    }
    await _save(state.copyWith(
      customJournals: nextJournals,
      followedJournals: nextFollowed,
      favoriteJournals: nextFavorites,
    ));
  }

  Future<void> removeCustomJournal(String id, String name) async {
    final nextJournals = List<Map<String, String>>.from(state.customJournals)
      ..removeWhere((j) => j['id'] == id);
    final nextFollowed = List<String>.from(state.followedJournals)..remove(name);
    final nextFavorites = List<String>.from(state.favoriteJournals)..remove(name);
    await _save(state.copyWith(
      customJournals: nextJournals,
      followedJournals: nextFollowed,
      favoriteJournals: nextFavorites,
    ));
  }

  Future<void> addCustomResearcher(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final nextResearchers = List<String>.from(state.customResearchers);
    if (!nextResearchers.any((r) => r.toLowerCase() == trimmed.toLowerCase())) {
      nextResearchers.insert(0, trimmed);
    }
    final nextFollowed = List<String>.from(state.followedAuthors);
    if (!nextFollowed.contains(trimmed)) nextFollowed.add(trimmed);
    await _save(state.copyWith(
      customResearchers: nextResearchers,
      followedAuthors: nextFollowed,
    ));
  }

  Future<void> removeCustomResearcher(String name) async {
    final nextResearchers = List<String>.from(state.customResearchers)
      ..remove(name);
    final nextFollowed = List<String>.from(state.followedAuthors)..remove(name);
    await _save(state.copyWith(
      customResearchers: nextResearchers,
      followedAuthors: nextFollowed,
    ));
  }
}

final preferencesProvider =
    NotifierProvider<PreferencesNotifier, ResearchPreferences>(
        PreferencesNotifier.new);

// Bookmarks
class BookmarksNotifier extends Notifier<List<Publication>> {
  @override
  List<Publication> build() {
    return ref.watch(localStorageProvider).getBookmarks();
  }

  bool isSaved(String id) => state.any((p) => p.id == id);

  Future<void> toggle(Publication pub) async {
    final storage = ref.read(localStorageProvider);
    final fb = ref.read(firebaseServiceProvider);
    final uid = ref.read(userProfileProvider).uid;
    final exists = isSaved(pub.id);
    if (exists) {
      await storage.removeBookmark(pub.id);
      state = state.where((p) => p.id != pub.id).toList();
      await fb.syncBookmark(uid, pub, false);
    } else {
      final stamped = pub.copyWith(fetchedAt: DateTime.now());
      await storage.saveBookmark(stamped);
      state = [stamped, ...state];
      await fb.syncBookmark(uid, stamped, true);
    }
  }
}

final bookmarksProvider =
    NotifierProvider<BookmarksNotifier, List<Publication>>(
        BookmarksNotifier.new);

// Collections
class CollectionsNotifier extends Notifier<List<SavedCollection>> {
  @override
  List<SavedCollection> build() {
    return ref.watch(localStorageProvider).getCollections();
  }

  Future<void> create(String name, {String description = ''}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final col = SavedCollection(
      id: 'col_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      description: description.trim(),
      createdAt: DateTime.now(),
    );
    await ref.read(localStorageProvider).saveCollection(col);
    state = [col, ...state];
  }

  Future<void> delete(String id) async {
    await ref.read(localStorageProvider).deleteCollection(id);
    state = state.where((c) => c.id != id).toList();
  }

  Future<void> togglePaperInCollection(
    String collectionId,
    String publicationId,
  ) async {
    final idx = state.indexWhere((c) => c.id == collectionId);
    if (idx < 0) return;
    final col = state[idx];
    final ids = List<String>.from(col.publicationIds);
    if (ids.contains(publicationId)) {
      ids.remove(publicationId);
    } else {
      ids.add(publicationId);
    }
    final updated = col.copyWith(publicationIds: ids);
    await ref.read(localStorageProvider).saveCollection(updated);
    final next = List<SavedCollection>.from(state);
    next[idx] = updated;
    state = next;
  }
}

final collectionsProvider =
    NotifierProvider<CollectionsNotifier, List<SavedCollection>>(
        CollectionsNotifier.new);

// Annotations (notes, tags, read status)
class AnnotationsNotifier extends Notifier<Map<String, PaperAnnotation>> {
  @override
  Map<String, PaperAnnotation> build() {
    return ref.watch(localStorageProvider).getAnnotations();
  }

  PaperAnnotation getFor(String id) =>
      state[id] ?? PaperAnnotation(publicationId: id);

  Future<void> markRead(Publication pub, {bool isRead = true}) async {
    final current = getFor(pub.id);
    final updated = current.copyWith(isRead: isRead, updatedAt: DateTime.now());
    await ref.read(localStorageProvider).saveAnnotation(updated);
    if (isRead) {
      await ref.read(localStorageProvider).recordRead(pub);
      ref.invalidate(readingHistoryProvider);
    }
    state = {...state, pub.id: updated};
  }

  Future<void> saveNoteAndTags(
    String publicationId,
    String note,
    List<String> tags,
  ) async {
    final current = getFor(publicationId);
    final updated = current.copyWith(
      note: note.trim(),
      tags: tags,
      updatedAt: DateTime.now(),
    );
    await ref.read(localStorageProvider).saveAnnotation(updated);
    state = {...state, publicationId: updated};
  }
}

final annotationsProvider =
    NotifierProvider<AnnotationsNotifier, Map<String, PaperAnnotation>>(
        AnnotationsNotifier.new);

// Reading history
final readingHistoryProvider = Provider<List<Publication>>((ref) {
  return ref.watch(localStorageProvider).getReadingHistory();
});

// Alerts
class AlertsNotifier extends Notifier<List<ResearchAlert>> {
  @override
  List<ResearchAlert> build() {
    return ref.watch(localStorageProvider).getAlerts();
  }

  Future<void> addAlert({
    required String query,
    required AlertType type,
    required AlertFrequency frequency,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final alert = ResearchAlert(
      id: 'alert_${DateTime.now().millisecondsSinceEpoch}',
      query: trimmed,
      type: type,
      frequency: frequency,
      createdAt: DateTime.now(),
    );
    await ref.read(localStorageProvider).saveAlert(alert);
    final uid = ref.read(userProfileProvider).uid;
    await ref.read(firebaseServiceProvider).syncAlert(uid, alert);
    state = [alert, ...state];
  }

  Future<void> toggleEnabled(String id) async {
    final idx = state.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    final updated = state[idx].copyWith(enabled: !state[idx].enabled);
    await ref.read(localStorageProvider).saveAlert(updated);
    final next = List<ResearchAlert>.from(state);
    next[idx] = updated;
    state = next;
  }

  Future<void> delete(String id) async {
    await ref.read(localStorageProvider).deleteAlert(id);
    state = state.where((a) => a.id != id).toList();
  }
}

final alertsProvider =
    NotifierProvider<AlertsNotifier, List<ResearchAlert>>(AlertsNotifier.new);

// Notifications inbox
class NotificationsNotifier extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() {
    return ref.watch(localStorageProvider).getNotifications();
  }

  Future<void> pushIfNew(AppNotification n) async {
    if (state.any((existing) => existing.id == n.id)) return;
    await ref.read(localStorageProvider).saveNotification(n);
    state = [n, ...state];
  }

  Future<void> markRead(String id) async {
    final idx = state.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    final updated = state[idx].copyWith(isRead: true);
    await ref.read(localStorageProvider).saveNotification(updated);
    final next = List<AppNotification>.from(state);
    next[idx] = updated;
    state = next;
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
        NotificationsNotifier.new);

// Discover feed state (supports pagination, refresh, hide irrelevant)
class FeedState {
  const FeedState({
    this.items = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.page = 1,
    this.hasMore = true,
    this.error,
  });

  final List<Publication> items;
  final bool isLoading;
  final bool isLoadingMore;
  final int page;
  final bool hasMore;
  final String? error;

  FeedState copyWith({
    List<Publication>? items,
    bool? isLoading,
    bool? isLoadingMore,
    int? page,
    bool? hasMore,
    String? error,
    bool clearError = false,
  }) {
    return FeedState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class FeedNotifier extends Notifier<FeedState> {
  FeedNotifier(this.tab);

  final FeedTab tab;

  @override
  FeedState build() {
    Future.microtask(() => loadInitial(forceRefresh: false));
    return const FeedState(isLoading: true);
  }

  Future<void> loadInitial({bool forceRefresh = true}) async {
    state = state.copyWith(isLoading: true, clearError: true, page: 1);
    final prefs = ref.read(preferencesProvider);
    final interests = [
      ...prefs.followedTopics,
      ...prefs.customKeywords,
    ];
    try {
      final items = await ref.read(publicationRepositoryProvider).fetchFeed(
            tab: tab,
            interests: interests,
            followedJournals: prefs.followedJournals,
            followedAuthors: prefs.followedAuthors,
            page: 1,
            forceRefresh: forceRefresh,
          );
      state = FeedState(
        items: items,
        isLoading: false,
        page: 1,
        hasMore: items.length >= 10,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.page + 1;
    final prefs = ref.read(preferencesProvider);
    final interests = [
      ...prefs.followedTopics,
      ...prefs.customKeywords,
    ];
    try {
      final more = await ref.read(publicationRepositoryProvider).fetchFeed(
            tab: tab,
            interests: interests,
            followedJournals: prefs.followedJournals,
            followedAuthors: prefs.followedAuthors,
            page: nextPage,
          );
      final existingIds = state.items.map((p) => p.id).toSet();
      final unique = more.where((p) => !existingIds.contains(p.id)).toList();
      state = state.copyWith(
        items: [...state.items, ...unique],
        isLoadingMore: false,
        page: nextPage,
        hasMore: unique.isNotEmpty,
      );
    } catch (_) {
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> hidePaper(String id) async {
    await ref.read(localStorageProvider).hidePaper(id);
    state = state.copyWith(
      items: state.items.where((p) => p.id != id).toList(),
    );
  }

  Future<void> archivePaper(Publication pub) async {
    await ref.read(archivedProvider.notifier).archive(pub);
    state = state.copyWith(
      items: state.items.where((p) => p.id != pub.id).toList(),
    );
  }
}

class ArchivedNotifier extends Notifier<List<Publication>> {
  @override
  List<Publication> build() {
    return ref.watch(localStorageProvider).getArchivedPapers();
  }

  Future<void> archive(Publication pub) async {
    await ref.read(localStorageProvider).archivePaper(pub);
    final stamped = pub.copyWith(fetchedAt: DateTime.now());
    state = [
      stamped,
      ...state.where((p) => p.id != pub.id),
    ];
  }

  Future<void> unarchive(String id) async {
    await ref.read(localStorageProvider).unarchivePaper(id);
    state = state.where((p) => p.id != id).toList();
  }

  Future<void> clearAll() async {
    await ref.read(localStorageProvider).clearArchived();
    state = const [];
  }
}

final archivedProvider =
    NotifierProvider<ArchivedNotifier, List<Publication>>(
        ArchivedNotifier.new);

final latestFeedProvider = NotifierProvider<FeedNotifier, FeedState>(
  () => FeedNotifier(FeedTab.latest),
);

final recommendedFeedProvider = NotifierProvider<FeedNotifier, FeedState>(
  () => FeedNotifier(FeedTab.recommended),
);

final trendingFeedProvider = NotifierProvider<FeedNotifier, FeedState>(
  () => FeedNotifier(FeedTab.trending),
);
