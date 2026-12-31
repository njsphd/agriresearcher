import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

import '../../domain/models/library_models.dart';
import '../../domain/models/publication.dart';
import '../../domain/models/user_profile.dart';

/// Offline-first Hive storage storing JSON-encoded records without codegen fragility.
class LocalStorageService {
  static const String _cacheBoxName = 'publications_cache';
  static const String _bookmarksBoxName = 'bookmarks';
  static const String _collectionsBoxName = 'collections';
  static const String _annotationsBoxName = 'annotations';
  static const String _historyBoxName = 'reading_history';
  static const String _alertsBoxName = 'alerts';
  static const String _notificationsBoxName = 'notifications';
  static const String _prefsBoxName = 'preferences';
  static const String _hiddenBoxName = 'hidden_papers';
  static const String _archivedBoxName = 'archived_papers';

  late final Box<String> _cacheBox;
  late final Box<String> _bookmarksBox;
  late final Box<String> _collectionsBox;
  late final Box<String> _annotationsBox;
  late final Box<String> _historyBox;
  late final Box<String> _alertsBox;
  late final Box<String> _notificationsBox;
  late final Box<String> _prefsBox;
  late final Box<String> _hiddenBox;
  late final Box<String> _archivedBox;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    _cacheBox = await Hive.openBox<String>(_cacheBoxName);
    _bookmarksBox = await Hive.openBox<String>(_bookmarksBoxName);
    _collectionsBox = await Hive.openBox<String>(_collectionsBoxName);
    _annotationsBox = await Hive.openBox<String>(_annotationsBoxName);
    _historyBox = await Hive.openBox<String>(_historyBoxName);
    _alertsBox = await Hive.openBox<String>(_alertsBoxName);
    _notificationsBox = await Hive.openBox<String>(_notificationsBoxName);
    _prefsBox = await Hive.openBox<String>(_prefsBoxName);
    _hiddenBox = await Hive.openBox<String>(_hiddenBoxName);
    _archivedBox = await Hive.openBox<String>(_archivedBoxName);
    _initialized = true;
  }

  // Feed cache
  Future<void> cacheFeed(String key, List<Publication> items) async {
    final payload = jsonEncode({
      'timestamp': DateTime.now().toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
    });
    await _cacheBox.put(key, payload);
  }

  ({DateTime timestamp, List<Publication> items})? readCachedFeed(String key) {
    final raw = _cacheBox.get(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final ts = DateTime.tryParse(decoded['timestamp'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final items = (decoded['items'] as List? ?? const [])
          .map((e) => Publication.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return (timestamp: ts, items: items);
    } catch (_) {
      return null;
    }
  }

  DateTime? getLastSyncTime() {
    final raw = _prefsBox.get('last_sync_time');
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> setLastSyncTime(DateTime time) async {
    await _prefsBox.put('last_sync_time', time.toIso8601String());
  }

  // Bookmarks
  List<Publication> getBookmarks() {
    return _bookmarksBox.values
        .map((raw) {
          try {
            return Publication.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<Publication>()
        .toList()
      ..sort((a, b) =>
          (b.fetchedAt ?? DateTime(2000)).compareTo(a.fetchedAt ?? DateTime(2000)));
  }

  bool isBookmarked(String id) => _bookmarksBox.containsKey(id);

  Future<void> saveBookmark(Publication pub) async {
    await _bookmarksBox.put(pub.id, jsonEncode(pub.toJson()));
  }

  Future<void> removeBookmark(String id) async {
    await _bookmarksBox.delete(id);
  }

  // Hidden / archived papers
  Set<String> getHiddenIds() => _hiddenBox.keys.cast<String>().toSet();

  Future<void> hidePaper(String id) async {
    await _hiddenBox.put(id, '1');
  }

  Future<void> unhidePaper(String id) async {
    await _hiddenBox.delete(id);
  }

  Future<void> clearHidden() async {
    await _hiddenBox.clear();
  }

  List<Publication> getArchivedPapers() {
    return _archivedBox.values
        .map((raw) {
          try {
            return Publication.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<Publication>()
        .toList()
      ..sort((a, b) =>
          (b.fetchedAt ?? DateTime(2000)).compareTo(a.fetchedAt ?? DateTime(2000)));
  }

  Future<void> archivePaper(Publication pub) async {
    await _hiddenBox.put(pub.id, '1');
    await _archivedBox.put(
      pub.id,
      jsonEncode(pub.copyWith(fetchedAt: DateTime.now()).toJson()),
    );
  }

  Future<void> unarchivePaper(String id) async {
    await _hiddenBox.delete(id);
    await _archivedBox.delete(id);
  }

  Future<void> clearArchived() async {
    for (final id in _archivedBox.keys.cast<String>()) {
      await _hiddenBox.delete(id);
    }
    await _archivedBox.clear();
  }

  // Collections
  List<SavedCollection> getCollections() {
    final items = _collectionsBox.values
        .map((raw) {
          try {
            return SavedCollection.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedCollection>()
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> saveCollection(SavedCollection col) async {
    await _collectionsBox.put(col.id, jsonEncode(col.toJson()));
  }

  Future<void> deleteCollection(String id) async {
    await _collectionsBox.delete(id);
  }

  // Annotations (notes, tags, read status)
  Map<String, PaperAnnotation> getAnnotations() {
    final map = <String, PaperAnnotation>{};
    for (final raw in _annotationsBox.values) {
      try {
        final ann = PaperAnnotation.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (ann.publicationId.isNotEmpty) {
          map[ann.publicationId] = ann;
        }
      } catch (_) {}
    }
    return map;
  }

  Future<void> saveAnnotation(PaperAnnotation ann) async {
    await _annotationsBox.put(ann.publicationId, jsonEncode(ann.toJson()));
  }

  // Reading history
  List<Publication> getReadingHistory() {
    return _historyBox.values
        .map((raw) {
          try {
            return Publication.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<Publication>()
        .toList()
      ..sort((a, b) =>
          (b.fetchedAt ?? DateTime(2000)).compareTo(a.fetchedAt ?? DateTime(2000)));
  }

  Future<void> recordRead(Publication pub) async {
    await _historyBox.put(
      pub.id,
      jsonEncode(pub.copyWith(fetchedAt: DateTime.now()).toJson()),
    );
  }

  // Alerts
  List<ResearchAlert> getAlerts() {
    return _alertsBox.values
        .map((raw) {
          try {
            return ResearchAlert.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<ResearchAlert>()
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveAlert(ResearchAlert alert) async {
    await _alertsBox.put(alert.id, jsonEncode(alert.toJson()));
  }

  Future<void> deleteAlert(String id) async {
    await _alertsBox.delete(id);
  }

  // Notifications
  List<AppNotification> getNotifications() {
    return _notificationsBox.values
        .map((raw) {
          try {
            return AppNotification.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<AppNotification>()
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveNotification(AppNotification notification) async {
    await _notificationsBox.put(
      notification.id,
      jsonEncode(notification.toJson()),
    );
  }

  // Preferences & Profile
  ResearchPreferences getPreferences() {
    final raw = _prefsBox.get('research_preferences');
    if (raw == null) return const ResearchPreferences();
    try {
      return ResearchPreferences.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const ResearchPreferences();
    }
  }

  Future<void> savePreferences(ResearchPreferences prefs) async {
    await _prefsBox.put('research_preferences', jsonEncode(prefs.toJson()));
  }

  UserProfile getProfile() {
    final raw = _prefsBox.get('user_profile');
    if (raw == null) return UserProfile.guest;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserProfile.guest;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _prefsBox.put('user_profile', jsonEncode(profile.toJson()));
  }
}
