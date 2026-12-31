class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
    this.institution = '',
    this.discipline = 'Agricultural Sciences',
    this.isGuest = true,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final String institution;
  final String discipline;
  final bool isGuest;

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? photoUrl,
    String? institution,
    String? discipline,
    bool? isGuest,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      institution: institution ?? this.institution,
      discipline: discipline ?? this.discipline,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'displayName': displayName,
    'email': email,
    'photoUrl': photoUrl,
    'institution': institution,
    'discipline': discipline,
    'isGuest': isGuest,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    uid: json['uid'] as String? ?? 'local_researcher',
    displayName: json['displayName'] as String? ?? 'Researcher',
    email: json['email'] as String? ?? '',
    photoUrl: json['photoUrl'] as String?,
    institution: json['institution'] as String? ?? '',
    discipline: json['discipline'] as String? ?? 'Agricultural Sciences',
    isGuest: json['isGuest'] as bool? ?? true,
  );

  static const UserProfile guest = UserProfile(
    uid: 'local_researcher',
    displayName: 'Guest Researcher',
    email: 'Local offline mode',
    institution: 'Set institution in Profile',
    discipline: 'Agricultural Sciences',
    isGuest: true,
  );
}

class ResearchPreferences {
  const ResearchPreferences({
    this.onboardingComplete = false,
    this.darkMode = false,
    this.hideReadInFeed = false,
    this.followedTopics = const ['rice_research', 'genomic_selection', 'plant_breeding'],
    this.customKeywords = const ['Oryza sativa', 'Genomic selection', 'QTL mapping'],
    this.followedJournals = const ['Theoretical and Applied Genetics', 'Rice'],
    this.favoriteJournals = const [],
    this.followedAuthors = const [],
    this.watchedGenes = const ['Xa23', 'Pi9', 'Bph14', 'Sub1', 'Saltol', 'Dro1'],
    this.customSubjects = const [],
    this.customJournals = const [],
    this.customResearchers = const [],
  });

  final bool onboardingComplete;
  final bool darkMode;
  final bool hideReadInFeed;
  final List<String> followedTopics;
  final List<String> customKeywords;
  final List<String> followedJournals;
  final List<String> favoriteJournals;
  final List<String> followedAuthors;
  final List<String> watchedGenes;
  final List<Map<String, String>> customSubjects;
  final List<Map<String, String>> customJournals;
  final List<String> customResearchers;

  ResearchPreferences copyWith({
    bool? onboardingComplete,
    bool? darkMode,
    bool? hideReadInFeed,
    List<String>? followedTopics,
    List<String>? customKeywords,
    List<String>? followedJournals,
    List<String>? favoriteJournals,
    List<String>? followedAuthors,
    List<String>? watchedGenes,
    List<Map<String, String>>? customSubjects,
    List<Map<String, String>>? customJournals,
    List<String>? customResearchers,
  }) {
    return ResearchPreferences(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      darkMode: darkMode ?? this.darkMode,
      hideReadInFeed: hideReadInFeed ?? this.hideReadInFeed,
      followedTopics: followedTopics ?? this.followedTopics,
      customKeywords: customKeywords ?? this.customKeywords,
      followedJournals: followedJournals ?? this.followedJournals,
      favoriteJournals: favoriteJournals ?? this.favoriteJournals,
      followedAuthors: followedAuthors ?? this.followedAuthors,
      watchedGenes: watchedGenes ?? this.watchedGenes,
      customSubjects: customSubjects ?? this.customSubjects,
      customJournals: customJournals ?? this.customJournals,
      customResearchers: customResearchers ?? this.customResearchers,
    );
  }

  Map<String, dynamic> toJson() => {
    'onboardingComplete': onboardingComplete,
    'darkMode': darkMode,
    'hideReadInFeed': hideReadInFeed,
    'followedTopics': followedTopics,
    'customKeywords': customKeywords,
    'followedJournals': followedJournals,
    'favoriteJournals': favoriteJournals,
    'followedAuthors': followedAuthors,
    'watchedGenes': watchedGenes,
    'customSubjects': customSubjects,
    'customJournals': customJournals,
    'customResearchers': customResearchers,
  };

  factory ResearchPreferences.fromJson(Map<String, dynamic> json) =>
      ResearchPreferences(
        onboardingComplete: json['onboardingComplete'] as bool? ?? false,
        darkMode: json['darkMode'] as bool? ?? false,
        hideReadInFeed: json['hideReadInFeed'] as bool? ?? false,
        followedTopics: List<String>.from(
          json['followedTopics'] as List? ??
              const ['rice_research', 'genomic_selection', 'plant_breeding'],
        ),
        customKeywords: List<String>.from(
          json['customKeywords'] as List? ??
              const ['Oryza sativa', 'Genomic selection', 'QTL mapping'],
        ),
        followedJournals: List<String>.from(
          json['followedJournals'] as List? ??
              const ['Theoretical and Applied Genetics', 'Rice'],
        ),
        favoriteJournals: List<String>.from(
          json['favoriteJournals'] as List? ?? const [],
        ),
        followedAuthors: List<String>.from(
          json['followedAuthors'] as List? ?? const [],
        ),
        watchedGenes: List<String>.from(
          json['watchedGenes'] as List? ??
              const ['Xa23', 'Pi9', 'Bph14', 'Sub1', 'Saltol', 'Dro1'],
        ),
        customSubjects: (json['customSubjects'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => e.map((k, v) => MapEntry(k.toString(), v.toString())))
            .toList(),
        customJournals: (json['customJournals'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => e.map((k, v) => MapEntry(k.toString(), v.toString())))
            .toList(),
        customResearchers: List<String>.from(
          json['customResearchers'] as List? ?? const [],
        ),
      );
}
