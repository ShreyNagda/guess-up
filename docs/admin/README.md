# Bujho Admin Panel Architecture & Operational Runbook

## 1. Overview

The Bujho Admin Panel provides management for Bujho game decks and their offline synchronization manifest. It guarantees zero data drift, version consistency, and high-performance offline-first gameplay for mobile clients.

---

## 2. Hard Boundary Matrix

To protect deck metadata and prevent accidental corruption, administrative capabilities are strictly segregated between dedicated tools:

| Feature / Capability | Decks Manager (`DecksManager.tsx`) | Bulk Words Editor (`BulkWordsEditor.tsx`) | Utilities (`AdminUtilities.tsx`) |
| :--- | :---: | :---: | :---: |
| **Create New Decks** |  Yes |  No |  No |
| **Delete Decks** |  Yes |  No |  No |
| **Edit Deck Metadata** (Name, Icon, Gradient, Visibility) |  Yes |  No |  No |
| **Edit Deck Slug ID** |  Initial Create Only (Permanent Lock) |  No |  No |
| **Bulk Word Ingestion** |  No (Single Deck) |  Yes (JSON Schema v2) |  No |
| **Atomic Manifest Bump** |  Yes (Per Deck) |  Yes (Batch Transaction) |  Yes (Full Rebuild) |
| **Export Words JSON** |  No |  Yes |  Yes |
| **Rebuild Manifest** |  No |  No |  Yes |

---

## 3. Bulk Words Editor Semantics

### 3.1 JSON Schema v2 Contract
The Bulk Words Editor accepts only JSON payloads conforming to `schemaVersion: 2`:

```json
{
  "schemaVersion": 2,
  "mode": "append",
  "decks": [
    {
      "id": "bollywood-buff",
      "words": [
        "Dil Chahta Hai",
        "Zindagi Na Milegi Dobara",
        "Lagaan"
      ]
    },
    {
      "id": "cricket-fever",
      "words": [
        "Wankhede",
        "Eden Gardens",
        "Helicopter Shot"
      ]
    }
  ]
}
```

### 3.2 Prohibited Payload Fields
Any metadata tampering in the payload is rejected upfront before preview:
- `version`
- `wordsCount`
- `updatedAt`
- `name`, `description`, `icon`, `gradient`, `sortOrder`, `isAvailable`, `isTrending`

### 3.3 Operating Modes
1. **`append` (Default)**:
   - Case-insensitively deduplicates words against existing words and payload duplicates.
   - Preserves original words in their existing order.
   - Appends new words to the end in the order specified in the payload.
   - **No-Op Protection**: If all words in the payload already exist in the deck, the deck is marked as no-op. Its version is **not** bumped and no Firestore write is issued.
2. **`replace`**:
   - Replaces the word list with the deduped payload.
   - **CLEAR Confirmation Gate**: If a deck is replaced with 0 words, the admin must explicitly type `CLEAR` to confirm.
   - **Mass Removal Warning Gate**: If >30% of existing words are removed, a high-severity warning checkbox must be acknowledged before the apply button is unlocked.

---

## 4. Concurrency & Manifest Integrity

1. **Preview Hash Verification**:
   - Every preview generates a SHA-256 hash of the JSON text. Any modification invalidates the preview immediately.
2. **Optimistic Concurrency Control**:
   - Applying bulk updates uses a Firestore transaction (`runTransaction`).
   - For every deck, the transaction checks `deckDoc.version === preview.currentVersion`.
   - If another administrator edited a deck during preview, the transaction immediately aborts with a descriptive stale error (`Stale preview race: Deck "xyz" version changed`).
3. **Atomic Manifest Updates**:
   - Every single-deck edit, deck deletion, or bulk words update updates both `decks/{id}` and `metadata/deck_versions` within the exact same transaction.
   - Mobile clients read only the small `metadata/deck_versions` document upon app startup to detect updates with a single document read.

---

## 5. Operational Procedures & Runbook

### 5.1 Rebuilding the Manifest
If Firestore deck documents ever drift from `metadata/deck_versions` (e.g. following direct database edits):
1. Navigate to **Admin Panel > Utilities & Maintenance**.
2. Review the **Manifest Health** card. It displays whether drift is detected, missing decks, and version discrepancies.
3. Click **Rebuild Manifest**.
4. The utility scans the entire `decks` collection, computes `wordsCount` and `version` for all docs, and writes `metadata/deck_versions` with `schemaVersion: 2` and `lastUpdatedAt: serverTimestamp()`.

### 5.2 Exporting and Backing Up Decks
- **Words-Only JSON (v2)**: Click **Download JSON** in the Utilities tab or Bulk Words Editor.
- **Full Backup**: Click **Download Full Backup (.json)** in Utilities before performing major word overhauls.

### 5.3 Rollback Safety Window
- Legacy Firestore `categories` collection is preserved during rollout.
- The Flutter client reads only from `decks` and `metadata/deck_versions`.
- If rollback to legacy app builds is needed, `categories` remains untouched until production sign-off.
