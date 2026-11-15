class AppConfig {
  static const int syncIntervalHours = 8; // range 6-12
  static const int cooldownCapacityPerDeck = 50;
  static const int bundledDeckCount = 4; // range 3-5
  static const int maxBatchWrites = 450; // Firestore hard limit is 500
  static const int minWordsPerDeckWarning = 20;
  static const int hiveSchemaVersion = 2;
  static const double replaceRemovalWarnRatio = 0.30; // >30% requires confirm
}
