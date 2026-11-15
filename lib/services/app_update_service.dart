import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUpdateInfo {
  final bool isAvailable;
  final bool isForced;
  final String latestVersion;
  final int latestBuild;
  final String title;
  final String message;
  final String updateUrl;

  const AppUpdateInfo({
    required this.isAvailable,
    required this.isForced,
    required this.latestVersion,
    required this.latestBuild,
    required this.title,
    required this.message,
    required this.updateUrl,
  });
}

class AppUpdateService {
  final FirebaseFirestore _firestore;

  AppUpdateService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const String _lastPromptMsKey = 'last_update_prompt_timestamp_ms';
  static const Duration _promptCooldown = Duration(hours: 24);

  Future<AppUpdateInfo?> checkForUpdate({bool forcePrompt = false}) async {
    try {
      final doc =
          await _firestore.collection('metadata').doc('app_config').get();
      if (!doc.exists) return null;

      final data = doc.data();
      if (data == null) return null;

      final latestVersion = (data['latestVersion'] ?? '').toString().trim();
      final latestBuild = (data['latestBuild'] as num?)?.toInt() ?? 0;
      final minRequiredBuild = (data['minRequiredBuild'] as num?)?.toInt() ?? 0;
      final forceUpdateRemote = data['forceUpdate'] == true;
      final title = (data['title'] ?? 'New Update Available! 🚀').toString();
      final message =
          (data['message'] ??
                  'A fresh new version of Bujho is available with new decks and improvements!')
              .toString();
      final updateUrl =
          (data['playStoreUrl'] ?? AppConfig.defaultPlayStoreUrl).toString();

      final currentBuild = AppConfig.buildNumber;
      final currentVersion = AppConfig.appVersion;

      final bool isHigherBuild = latestBuild > currentBuild;
      final bool isHigherVersion = _isVersionHigher(
        latestVersion,
        currentVersion,
      );

      final bool isAvailable = isHigherBuild || isHigherVersion;
      if (!isAvailable) return null;

      final bool isForced =
          forceUpdateRemote || (minRequiredBuild > currentBuild);

      if (!isForced && !forcePrompt) {
        final prefs = await SharedPreferences.getInstance();
        final lastPrompt = prefs.getInt(_lastPromptMsKey) ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastPrompt < _promptCooldown.inMilliseconds) {
          return null; // Throttle non-forced updates
        }
      }

      return AppUpdateInfo(
        isAvailable: true,
        isForced: isForced,
        latestVersion: latestVersion.isNotEmpty ? latestVersion : 'Next',
        latestBuild: latestBuild,
        title: title,
        message: message,
        updateUrl: updateUrl,
      );
    } catch (e) {
      debugPrint('[AppUpdateService] Error checking for update: $e');
      return null;
    }
  }

  Future<void> recordPromptShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastPromptMsKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  static bool _isVersionHigher(String remote, String local) {
    if (remote.isEmpty || local.isEmpty) return false;
    final rParts = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }
}
