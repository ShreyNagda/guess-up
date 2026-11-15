## Plan: Bujho Offline Deck Sync Migration

Implement a strict offline-first deck architecture with one canonical Dart deck model, version-verified Firestore manifest sync, Hive-authoritative gameplay reads, local-only cooldowns, and a hard admin boundary between single-deck metadata editing and bulk words-only editing. The rollout is split into prioritized phases that minimize user risk, protect existing data, and preserve rollback paths.

**Steps**
1. Phase 0: Program safeguards and release controls (highest priority).
2. Define non-negotiable invariants in a central policy section (code comments + docs): one canonical Deck model; words are List<String>; client read-only Firestore; bulk JSON words-only; append default; no-op append skip.
3. Add frontend styling invariant for landing/admin updates: prefer modern Tailwind utility patterns and composition (shared utility primitives, variants, and tokens), and avoid legacy inline custom class definitions inside components.
4. Add feature flags and kill switches for migration and sync paths: enableNewDeckStore, enableManifestSync, enableBulkWordsEditor, enableDevReseed.
5. Add telemetry event contracts before behavior changes: bootstrap started/completed, sync manifest read, decks downloaded, migration status, cooldown reset reason.
6. Prepare rollback strategy docs and operational runbook: categories fallback window, manifest rebuild utility path, emergency reseed path.
6. Phase 1: Canonical domain model and config constants.
7. Create AppConfig constants exactly per spec in core config and wire all prior magic numbers to these constants.
8. Implement canonical domain models: Deck + DeckGradient + GradientType + slug utilities + deckIdPattern.
9. Add strict validators in domain layer for slug shape, gradient colors count/range, stops ordering/range, and non-empty trimmed words.
10. Ensure Deck is the only model consumed by UI/game/sync/cooldown APIs; all existing references to legacy category model are marked for replacement.
11. Phase 2: Mapper-only data boundaries.
12. Implement one mapper module with exactly these pathways: Firestore→Deck, Deck→Firestore, Hive→Deck, Deck→Hive.
13. Implement color conversions (#RRGGBB/#AARRGGBB <-> ARGB int) with clear validation errors.
14. Implement Firestore backward compatibility parsing for legacy gradient List<String> and partial gradient map defaults.
15. Enforce that DeckMapper.toFirestore never writes updatedAt (caller responsibility), always recomputes wordsCount from words.length.
16. Phase 3: Hive storage architecture and migration.
17. Add new Hive boxes: decks, app_meta, cooldowns; add DeckHive adapter (typeId 30) and registration before box open.
18. Implement one-time migration path from old categories box into decks box with slug sanitation and collision suffixing (-2, -3, ...), preserving all words.
19. During migration, assign version=1 and null timestamps for migrated rows; convert legacy gradient list to canonical linear gradient defaults.
20. Persist schema_version=2 only after successful migration write set; on migration failure leave old box untouched and show one-time non-blocking UI banner.
21. Implement grace-period cleanup: once schema_version==2 and next launch succeeds, delete old categories box and set migrated_box_cleaned=true.
22. Add corrupt-box recovery path: catch open/read corruption, delete box from disk, reseed from bundle, then resume normal sync.
23. Phase 4: Asset bootstrap policy.
24. Add assets/data.json with schemaVersion=2 and exactly 4 bundled decks matching slug contract and canonical gradient shape.
25. Implement bootstrap seeding logic: read data.json only when decks box is empty; set bundled_seeded_ms and bundled_schema_version.
26. Add debug-only reseed action: wipe decks + cooldowns + last_full_check_ms and reseed from asset.
27. Enforce no automatic re-read of data.json after first seed; bundle updates never auto-overwrite user/device state.
28. Phase 5: Firestore architecture and sync service.
29. Move client read paths to decks collection and metadata/deck_versions manifest only; remove all client reads from categories.
30. Build DeckSyncService with required API: bootstrap, maybeScheduledCheck, checkForUpdates, downloadDeck, checkInterval.
31. Implement scheduled check throttle using app_meta last_full_check_attempt_ms and AppConfig.syncIntervalHours.
32. Implement checkForUpdates flow: one manifest read per check, compare per-deck version local vs remote, queue only outdated decks.
33. Implement sequential downloadDeck flow (no parallelism): read deck doc, verify expectedRemoteVersion match, map, write Hive, wipe deck cooldown.
34. Handle drift and missing docs defensively: skip deck if manifest/doc mismatch, never delete local deck on remote absence, log warning.
35. Swallow Firestore errors in sync path: leave Hive untouched and keep app playable.
36. Ensure client app has zero Firestore write calls; all writes removed or compile-blocked from client code paths.
37. Phase 6: Local cooldown and session no-repeat.
38. Add CooldownStore keyed by deckId with normalized words (lowercase+trim+collapse spaces) and FIFO cap of 50 per deck.
39. Add in-memory session exclusion set per active game; clear on game end or deck change.
40. Word pick algorithm: exclude session + cooldown; if exhausted, reset deck cooldown once and retry while preserving session set.
41. On game end, append session words to cooldown, trim capacity, persist.
42. Enforce local-only rule: cooldown logic has no Firestore dependencies.
43. Phase 7: Flutter UI integration.
44. Startup/splash behavior: if decks box non-empty, skip blocking state and go to home instantly; show Preparing decks only when empty first install.
45. Deck list source of truth is Hive only; network state is represented via sync status chip (Up to date/Checking/Offline/Updated N decks).
46. Implement pull-to-refresh to call checkForUpdates(force: true) and show result snackbar only when decksAdded+decksUpdated > 0.
47. Use DeckGradient rendering with begin/end alignment lookup and fallbacks for unknown values with debug logging.
48. Update settings/debug screen with last_full_check_ms display, Check now button, hidden 7-tap dev actions (clear cache + reseed).
49. Ensure game screen and randomizer consume Deck/CooldownStore only; no Firestore calls.
50. Phase 8: Admin panel hard boundary implementation.
51. Single-deck editor (full metadata + words + create/delete) implemented as only path that can create/delete decks.
52. Enforce slug contract in editor: live validation, auto-slug from name before create, immutable ID after manual edit or creation.
53. Single-deck save/delete use Firestore transaction that updates both deck document and manifest entry atomically with version bump and server timestamps.
54. Bulk Words Editor is words-only and cannot create/delete decks or edit metadata fields.
55. Build words-only JSON schema parser with default mode append when mode omitted; reject unknown modes.
56. Validation rules: schemaVersion match, IDs exist and valid, strings list only, trim empties with warnings, dedupe payload case-insensitively.
57. Append mode behavior: preserve existing order, append only new words in payload order, skip no-op decks with no version bump.
58. Replace mode behavior: replace with deduped payload, CLEAR confirmation required for empty replace, >30% removal confirmation warning.
59. Preview gate: hash payload, require fresh preview before apply, invalidate preview on any text edit.
60. Apply flow: transaction with optimistic version re-check against preview snapshot; abort entire apply on stale deck.
61. Large target fallback (>450 docs): sequential transactions and final manifest write with explicit warning and rebuild-manifest recovery guidance.
62. Add export current words (words-only schema) and admin settings actions: bulk editor link, rebuild manifest, full backup export, dev-only restore.
63. Phase 9: Firestore migration and rollout.
64. Implement one-time admin migration script categories→decks using slug sanitation, collision suffixing, version=1, server updatedAt, derived wordsCount.
65. Run rebuild-manifest utility to regenerate metadata/deck_versions from decks collection.
66. Roll out client that reads decks only; keep categories for minimum 2 weeks as rollback safety.
67. After stability window and backup verification, clean up categories collection.
68. Phase 10: Acceptance verification and launch sign-off.
69. Build acceptance checklist automation + manual scripts covering all scenarios in spec section 12.
70. Validate read-cost goals explicitly: fresh offline install zero reads; unchanged online launch exactly one manifest read; single deck change causes manifest+deck reads only.
71. Validate boundary guarantees: bulk editor cannot create/delete decks; unknown IDs block apply; no-op append causes no write/version bump.
72. Validate migration guarantees: no data loss from old Hive categories, valid slugs, version initialization, gradient legacy rendering compatibility.
73. Validate security/ownership guarantees: no client Firestore writes; admin-only write paths and transactions enforce manifest consistency.
74. Produce final pass/fail matrix with notes, logs, and remediation for any failed criteria before production rollout.

**Relevant files**
- lib/core/app_config.dart — add defaults and replace hard-coded values.
- lib/domain/models/deck.dart — canonical Deck/DeckGradient model + slug utilities.
- lib/data/mappers/deck_mappers.dart — only permitted Firestore/Hive mappers.
- lib/data/local/hive/deck_hive.dart — DeckHive adapter model.
- lib/data/local/hive/hive_boxes.dart — box names, open order, adapter registration.
- lib/data/migration/deck_hive_migration.dart — old categories -> decks migration and cleanup logic.
- lib/data/bootstrap/deck_asset_bootstrap.dart — one-time asset seeding and dev reseed.
- assets/data.json — bundled deck bootstrap payload.
- pubspec.yaml — asset registration for data.json.
- lib/data/sync/deck_sync_service.dart — manifest-based sync and deck download flow.
- lib/data/cooldown/cooldown_store.dart — local cooldown FIFO implementation.
- lib/data/game/session_word_tracker.dart — per-session no-repeat in-memory set.
- lib/presentation/splash/* — first-install empty-box preparation state.
- lib/presentation/decks/* — Hive-backed deck list, status chip, pull-to-refresh integration.
- lib/presentation/game/* — integrate session/cooldown selection path with Deck only.
- lib/presentation/settings/* — last-check UI, force-check action, hidden dev reseed action.
- landing/lib/firestore.ts — admin write transactions, manifest updates, bulk words operations.
- landing/components/admin/DecksManager.tsx — single-deck GUI editor behavior and slug immutability UX.
- landing/components/admin/BulkWordsEditor.tsx — words-only JSON workflow, validate/preview/apply/export.
- landing/app/admin/page.tsx — admin routes to single-deck and bulk words tools.
- firestore.rules — read/write policy sketch reflecting read-only client and admin-only writes.
- scripts/migrate_categories_to_decks.* — one-time Firestore migration utility.
- docs/admin/README.md — hard boundary matrix, mode semantics, and operational guidance.

**Verification**
1. Fresh install offline: verify decks box seeded from bundle and gameplay starts with zero network dependency.
2. Second launch online with no remote changes: verify one manifest read and zero deck downloads.
3. Single-deck admin edit: verify deck version increments by exactly 1 and manifest entry updates in same transaction.
4. Client update fetch: verify only changed deck is downloaded when manifest version exceeds local.
5. Pull-to-refresh offline: verify Offline chip state, no crashes, and unchanged Hive data.
6. Bulk append preview/apply: verify +new count, skipped duplicates count, preserved existing order, version bump only for changed decks.
7. Bulk replace preview/apply: verify deduped payload replacement, removal counts, safeguards for empty/CLEAR and >30% removal.
8. Bulk append all-duplicates case: verify no-op deck skipped and no version bump/no writes.
9. Unknown deck IDs in payload: verify grouped validation errors and Apply disabled.
10. Payload tampering with version/updatedAt/wordsCount: verify hard validation failure.
11. Stale preview race: modify deck after preview and verify apply transaction aborts with stale message.
12. Slug behavior: auto-slug generation, regex validation, collision blocking, immutable ID after create.
13. Hive migration from old categories: verify all words preserved, version initialized to 1, valid unique slugs, no data loss.
14. Cooldown behavior: no repeats within session; across sessions last 50 normalized words excluded per deck.
15. Legacy gradient compatibility: list-based gradient migrates/renders as linear default.
16. Client Firestore write audit: static search confirms no write APIs invoked in mobile client paths.
17. Manifest rebuild utility: verify repair of intentionally drifted manifest.
18. Corrupt Hive recovery: force corruption path and verify reset + reseed + continued playability.
19. Produce pass/fail report mapped one-to-one with acceptance criteria list.

**Decisions**
- Included scope: full architecture transition for Flutter client, Hive storage, sync service, admin writing flows, Firestore migration path, and acceptance validation.
- Explicitly excluded from normal operations: automatic bundle refresh after first seed, word-level Firestore documents, client-side Firestore writes, and bulk editor metadata/deck lifecycle edits.
- Sync consistency rule: no local deck deletion on remote absence; local playability is prioritized over aggressive reconciliation.
- Bulk editor policy: append is default; no-op append writes are skipped with no version bump.
- ID policy: slug IDs immutable after creation and never auto-regenerated post-create.

**Further Considerations**
1. Release sequencing recommendation: ship phases 1-5 behind feature flags, then enable phase 8 admin bulk tooling after sync metrics stabilize.
2. Operational recommendation: schedule a dry-run migration in staging with manifest rebuild rehearsal before production categories->decks cutover.
3. QA recommendation: maintain scripted seed payload fixtures for append/replace/stale-preview edge cases to prevent regressions.
