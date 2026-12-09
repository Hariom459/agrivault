# System Architecture

AgriVault is designed around an **offline-first, tenant-isolated mobile ledger architecture** built with Flutter, SQLite (`sqflite`), Provider, and Firebase (Authentication + Cloud Storage). Every operational workflow—creating trades, recording partial settlements, auditing counterparty credit, or exporting receipts—executes synchronously against a local per-user SQLite database first, then synchronizes asynchronously to private cloud storage.

---

## High-Level Component Topology

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Flutter UI & Providers)"]
        Shell["MainShell (4-Tab Navigation + Sync Pill)"]
        Home["HomePage & GrainRefreshOverlay"]
        Trade["TranPage (/edit_transaction) & TransactionDetailsPage"]
        History["HistoryPage (Search + HistoryFilterOptions)"]
        Parties["PartyDirectoryPage & EditPartyContactDialog"]
        Intel["CustomerIntelligenceScreen & MarketInsightsScreen"]
        ExportUI["ExportPage & BackupPage"]
        Providers["ProfileProvider & LocaleProvider"]
    end

    subgraph Domain["Services & Business Logic"]
        Auth["AuthService (Firebase Auth + Google Sign-In)"]
        Sync["SyncService (2s Debounced Queue + Fresh-Device Restore)"]
        Backup["BackupService (v7–v12 JSON Snapshot & Deduplication)"]
        IntelSvc["CustomerIntelligenceService (Health Scoring Engine)"]
        MarketSvc["MarketInsightsService (Open-Meteo + MSP / DGFT)"]
        ExportSvc["ExportService (PDF & 3-Sheet Excel Generator)"]
    end

    subgraph Storage["Isolated Local & Cloud Persistence"]
        DB["DatabaseHelper (SQLite Schema v12)"]
        LocalFile["agrivault_<uid>.db / agrivault_guest.db"]
        Cloud["Firebase Storage: users/<uid>/backups/latest.json"]
        Weather["Open-Meteo Forecast API"]
    end

    UI --> Providers
    UI --> Domain
    Providers --> Auth
    Domain --> DB
    DB --> LocalFile
    DB -- "onLocalMutation()" --> Sync
    Sync --> Backup
    Backup --> Cloud
    Auth -- "signOut() -> 3s best-effort sync + closeDatabase()" --> Sync
    MarketSvc --> Weather
```

---

## Multi-Tenant Data Isolation Model

To prevent cross-account data exposure on shared physical devices, AgriVault enforces strict database-file isolation per authenticated user:

| Identity State | Active SQLite File | Purpose |
|---|---|---|
| Authenticated Firebase User | `agrivault_<sanitized_uid>.db` | Private ledger, parties, payment events, and user profile |
| Unauthenticated / Guest Session | `agrivault_guest.db` | Isolated sandbox session prior to authentication |
| Legacy Upgrade (`agrivault.db`) | Renamed to `agrivault.db.migrated` | Safely migrated once via `_migrateLegacyDbIfOwner` only when user ownership matches (email match, or empty `users` table with existing `transactions`) |

### Session Transition & Concurrency Safety

1. **Serialized Database Opening**: `DatabaseHelper` coordinates opening through `_openingDb` to prevent race conditions when multiple widgets or listeners initialize concurrently.
2. **Idempotent Profile Upsert**: `ensureUserProfile` uses `ConflictAlgorithm.ignore` and case-insensitive `LOWER(email)` queries so repeated logins or Google Sign-In refreshes never trigger `SQLITE_CONSTRAINT_UNIQUE` failures.
3. **Clean Sign-Out Lifecycle**: `AuthService.signOut()` executes up to a **3-second best-effort cloud sync**, invokes `SyncService().resetOnSignOut()`, and calls `DatabaseHelper().closeDatabase()` before clearing authentication state so the next account on the device starts from a clean handle.

---

## SQLite Schema Evolution (v1 – v12)

`DatabaseHelper._initDB` manages SQLite schema upgrades idempotently using `_addColumnIfNotExists` where columns are appended, ensuring upgrades from any historical schema succeed without duplicate-column errors.

| Version | Migration Highlights |
|---|---|
| **v1 – v3** | Core `users` and `transactions` tables for grain trading records |
| **v4** | Added `chargesPerQuintal` to `transactions` for cleaning/processing billing |
| **v5** | Added `operationType` to distinguish grain trading from cleaning work |
| **v6** | Introduced `parties` table, `partyId` foreign reference, and transaction backfill |
| **v7** | Added settlement lifecycle columns (`paymentStatus`, `amountPaid`, `outstandingAmount`, `paymentReceivedDate`, `paymentNotes`, `createdAt`, `updatedAt`, `paymentReceivedAt`) and `app_metadata` |
| **v8** | Added `payment_events` ledger table and persisted `transactionNote` |
| **v9** | Added `legacyPaidBaseline` for accurate partial-payment reconciliation |
| **v10** | Added `idx_transactions_partyId` index and `_mergeDuplicatePartiesByName` deduplicating records by `normalizedName` |
| **v11** | Added `tradeDirection` (`sale` vs. `purchase`) on `transactions` |
| **v12** | Backfilled initial `payment_events` rows for upfront paid transactions & unified export reconciliation |

---

## Customer Intelligence Scoring Engine

`CustomerIntelligenceService.computeHealthScore` evaluates each counterparty (`PartyModel`) and their linked transactions on a **0–100 scale** across four weighted dimensions:

| Dimension | Max Weight | Evaluation Basis |
|---|---|---|
| **Payment Discipline** | 40% | `paymentCompletionRatio` across total invoiced value |
| **Business Volume** | 30% | Cumulative trade and service volume scaled up to `₹1,000,000` |
| **Order Frequency** | 20% | Transaction count scaled up to `20` entries |
| **Relationship Age** | 10% | Account tenure scaled up to `365` days |

Each computed `CustomerHealthScore` stores explicit point breakdowns for all four components, generated `topRiskFactors`, and a plain-language `statusReason` explaining the assigned tier:

- `>= 90`: **Premium Partner**
- `>= 75`: **Trusted Partner**
- `>= 50`: **Standard Account**
- `>= 30`: **Attention Needed**
- `< 30`: **Action Required**

---

## Export & Reporting Engine

`ExportService` generates deterministic binary deliverables directly on device without external server roundtrips:

- **PDF Statements (`exportToPdf` / `buildPdfBytes`)**: Powered by `pdf` (`^3.11.3`), formats financial statements using `_pdfSafeText` (mapping `₹` to `Rs. ` and stripping unsupported non-Latin1 characters for reliable Helvetica rendering).
- **Excel Workbooks (`exportToExcel` / `buildExcelBytes`)**: Powered by `excel` (`^4.0.6`), exports a three-sheet workbook (`Summary`, `Transactions`, and `Payment Ledger`) with filtered `paymentMethod` accuracy and safe `firstWhere(..., orElse: ...)` lookups.
