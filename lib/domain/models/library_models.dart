class SavedCollection {
  const SavedCollection({
    required this.id,
    required this.name,
    required this.createdAt,
    this.description = '',
    this.publicationIds = const [],
  });

  final String id;
  final String name;
  final String description;
  final List<String> publicationIds;
  final DateTime createdAt;

  SavedCollection copyWith({
    String? name,
    String? description,
    List<String>? publicationIds,
  }) {
    return SavedCollection(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      publicationIds: publicationIds ?? this.publicationIds,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'publicationIds': publicationIds,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedCollection.fromJson(Map<String, dynamic> json) =>
      SavedCollection(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'Collection',
        description: json['description'] as String? ?? '',
        publicationIds: List<String>.from(
          json['publicationIds'] as List? ?? const [],
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class PaperAnnotation {
  const PaperAnnotation({
    required this.publicationId,
    this.note = '',
    this.tags = const [],
    this.isRead = false,
    this.updatedAt,
  });

  final String publicationId;
  final String note;
  final List<String> tags;
  final bool isRead;
  final DateTime? updatedAt;

  PaperAnnotation copyWith({
    String? note,
    List<String>? tags,
    bool? isRead,
    DateTime? updatedAt,
  }) {
    return PaperAnnotation(
      publicationId: publicationId,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      isRead: isRead ?? this.isRead,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'publicationId': publicationId,
    'note': note,
    'tags': tags,
    'isRead': isRead,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory PaperAnnotation.fromJson(Map<String, dynamic> json) =>
      PaperAnnotation(
        publicationId: json['publicationId'] as String? ?? '',
        note: json['note'] as String? ?? '',
        tags: List<String>.from(json['tags'] as List? ?? const []),
        isRead: json['isRead'] as bool? ?? false,
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String)
            : null,
      );
}

enum AlertType { keyword, journal, author }

enum AlertFrequency { daily, weekly }

class ResearchAlert {
  const ResearchAlert({
    required this.id,
    required this.query,
    required this.type,
    required this.frequency,
    required this.createdAt,
    this.enabled = true,
    this.lastTriggeredAt,
  });

  final String id;
  final String query;
  final AlertType type;
  final AlertFrequency frequency;
  final bool enabled;
  final DateTime createdAt;
  final DateTime? lastTriggeredAt;

  ResearchAlert copyWith({
    bool? enabled,
    AlertFrequency? frequency,
    DateTime? lastTriggeredAt,
  }) {
    return ResearchAlert(
      id: id,
      query: query,
      type: type,
      frequency: frequency ?? this.frequency,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
      lastTriggeredAt: lastTriggeredAt ?? this.lastTriggeredAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'query': query,
    'type': type.name,
    'frequency': frequency.name,
    'enabled': enabled,
    'createdAt': createdAt.toIso8601String(),
    'lastTriggeredAt': lastTriggeredAt?.toIso8601String(),
  };

  factory ResearchAlert.fromJson(Map<String, dynamic> json) => ResearchAlert(
    id: json['id'] as String? ?? '',
    query: json['query'] as String? ?? '',
    type: AlertType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => AlertType.keyword,
    ),
    frequency: AlertFrequency.values.firstWhere(
      (e) => e.name == json['frequency'],
      orElse: () => AlertFrequency.daily,
    ),
    enabled: json['enabled'] as bool? ?? true,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now(),
    lastTriggeredAt: json['lastTriggeredAt'] != null
        ? DateTime.tryParse(json['lastTriggeredAt'] as String)
        : null,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.publicationId,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? publicationId;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    createdAt: createdAt,
    publicationId: publicationId,
    isRead: isRead ?? this.isRead,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'publicationId': publicationId,
    'isRead': isRead,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        publicationId: json['publicationId'] as String?,
        isRead: json['isRead'] as bool? ?? false,
      );
}
