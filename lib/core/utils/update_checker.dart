import 'dart:convert';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';

class UpdateInfo {
  const UpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.releaseUrl,
    required this.releaseNotes,
    required this.hasUpdate,
    this.apkDownloadUrl,
  });

  final String latestVersion;
  final String currentVersion;
  final String releaseUrl;
  final String releaseNotes;
  final bool hasUpdate;
  final String? apkDownloadUrl;
}

class UpdateChecker {
  UpdateChecker._();

  static const String latestReleaseApiUrl =
      'https://api.github.com/repos/njsphd/agriresearcher/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/njsphd/agriresearcher/releases';

  static Future<UpdateInfo> checkForUpdates() async {
    final response = await http
        .get(
          Uri.parse(latestReleaseApiUrl),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': AppConstants.userAgent,
          },
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception('GitHub returned HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final rawTag = (json['tag_name'] as String? ?? '').trim();
    final latestVersion = rawTag.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
    final releaseUrl = json['html_url'] as String? ?? releasesPageUrl;
    final body = (json['body'] as String? ?? '').trim();

    String? apkUrl;
    final assets = json['assets'] as List? ?? const [];
    for (final a in assets) {
      if (a is! Map) continue;
      final name = (a['name'] as String? ?? '').toLowerCase();
      if (name.endsWith('.apk')) {
        apkUrl = a['browser_download_url'] as String?;
        break;
      }
    }

    final hasUpdate = _isNewerVersion(latestVersion, AppConstants.appVersion);
    return UpdateInfo(
      latestVersion: latestVersion.isEmpty ? AppConstants.appVersion : latestVersion,
      currentVersion: AppConstants.appVersion,
      releaseUrl: releaseUrl,
      releaseNotes: body,
      hasUpdate: hasUpdate,
      apkDownloadUrl: apkUrl,
    );
  }

  static bool _isNewerVersion(String remote, String local) {
    List<int> parse(String v) => v
        .split('+')[0]
        .split('-')[0]
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();

    final r = parse(remote);
    final l = parse(local);
    final maxLen = r.length > l.length ? r.length : l.length;
    for (var i = 0; i < maxLen; i++) {
      final rv = i < r.length ? r[i] : 0;
      final lv = i < l.length ? l[i] : 0;
      if (rv > lv) return true;
      if (rv < lv) return false;
    }
    return false;
  }
}
