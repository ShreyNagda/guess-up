class AppConfig {
  static const int syncIntervalHours = 8; // range 6-12
  static const int cooldownCapacityPerDeck = 50;
  static const int bundledDeckCount = 8; // 8 bundled starter decks in data.json
  static const int maxBatchWrites = 450; // Firestore hard limit is 500
  static const int minWordsPerDeckWarning = 20;
  static const int hiveSchemaVersion = 2;
  static const double replaceRemovalWarnRatio = 0.30; // >30% requires confirm

  // App versioning & remote update
  static const String appVersion = '2.1.0';
  static const int buildNumber = 12;

  static const String defaultPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.shreynagda.guess_up';

  // Feature flags & kill switches
  static const bool enableNewDeckStore = true;
  static const bool enableManifestSync = true;
  static const bool enableDevReseed = true;
}
