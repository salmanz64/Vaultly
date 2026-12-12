# Vaultly

A private, offline-first personal expense & budget tracker for Android in India.

> Status: **Complete** — all seven phases implemented. Vaultly is a fully
> offline personal expense tracker with SMS detection, budgets, analytics,
> notifications and privacy lock.

## Recent updates

- **Chart axis fix**: trend/weekly chart Y-axis labels now show rupees
  correctly (the old code multiplied rupee values by 100 again, producing
  nonsense ticks like `₹1,031.25` for a ₹10 axis). Steps are now rounded to
  clean values and covered by a regression test.
- **Optional title**: the transaction form's title is now optional;
  it auto-fills from merchant → category → "Expense"/"Income".
- **Recurring budgets**: budgets (overall or per category) can be set to
  "Use every month" via a switch in the budget editor. Templates are stored
  in preferences and applied from their start month onward; an explicit
  budget for a month always wins.
- **Month-by-month budget history**: the Budgets tab has a "Month by month"
  section (last 6 months) showing budget, spend and remaining balance for
  the overall budget or any chosen category (dropdown).
- **Review screen redesign**: each pending SMS card now shows the category
  on its own row and the confidence on its own row with a progress bar.
  The displayed confidence now matches the suggestion used for the
  Confirm decision, and a certain suggestion is only auto-applied if its
  category matches the transaction type.
- **Configurable SMS backfill window**: Settings → Privacy → "SMS backfill
  window" (slider, 7–365 days, default 90). Only the last N days are
  backfilled when SMS permission is granted.
- **Tab crossfade animation**: switching bottom-nav tabs now crossfades
  (220 ms) instead of snapping.

## Architecture

Feature-first, MVVM + Clean Architecture:

```
lib/
  main.dart                  # entry point + ProviderScope
  app.dart                   # MaterialApp, theme selection
  core/
    constants/               # strings, seed categories, merchant rules
    database/                # Drift tables, DAOs, converters, AppDatabase
    di/                      # Riverpod providers (manual DI)
    domain/                  # shared enums
    theme/                   # colours, typography, spacing, icons, ThemeData
    utils/                   # money (paise), dates
  features/
    home/                    # dashboard (domain + viewmodels + presentation)
    transactions/            # list, search, add sheet, repository
    categories/              # repository (CRUD + safe reassignment)
    budgets/                 # repository + budgets screen
    analytics/               # real, DB-backed metrics and pie chart
    settings/                # preferences + privacy controls
    shell/                   # bottom navigation host
  shared/widgets/            # reusable cards, tiles, meters, empty states
```

Layers: `presentation` (widgets) → `viewmodels` (Riverpod notifiers/providers)
→ `data` (repositories) → `core/database` (Drift DAOs) → SQLite.
Pure calculation logic lives in `domain` and is unit-tested without Flutter.

## Database

Drift schema version 1, six normalized tables:

| Table | Purpose |
|---|---|
| `categories` | Custom/default categories, icon, colour, type, archived flag |
| `transactions` | Income/expense rows; amounts in **integer paise**; dedupe key |
| `budgets` | Overall + per-category monthly budgets, carry-forward flag |
| `merchant_mappings` | Built-in and learned merchant → category rules |
| `sms_records` | Hash + extracted fields only (never the SMS body) |
| `user_preferences` | JSON key/value settings |

Foreign keys are enabled in `beforeOpen`. Deleting a category reassigns its
transactions inside a single `AppDatabase.transaction` so data is never orphaned.
Unique indexes prevent duplicate transactions (`dedupe_key`, `reference_id`)
and duplicate SMS records (`message_hash`).

Regenerate code after touching the schema:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Dependencies & configuration

- **flutter_riverpod 3.3** — state management and DI.
- **drift 2.29 / drift_flutter 0.2.7** — SQLite. Pinned to this line because
  newer `drift_dev` releases require an analyzer version newer than the one
  bundled with Flutter 3.35.7.
- **fl_chart 1.3** — analytics pie chart (Phase 4 surface, real data).
- **flutter_local_notifications 20** — Android build requires core library
  desugaring; configured in `android/app/build.gradle.kts`.
- **flutter_secure_storage 10** — reserved for future secrets (no secrets are
  stored in SQLite).
- **intl**, **uuid**, **path_provider** — formatting, IDs, file paths.

Android: `minSdk 23`, `applicationId com.vaultly.app`, app label `Vaultly`.
`READ_SMS` is declared in the manifest but is **opt-in**: the runtime
permission is only requested after the in-app explanation screen, and only
when the user enables SMS tracking. No SMS-send permission is requested.

## Verification

```bash
flutter analyze                 # 0 issues
flutter test                    # 52 tests
flutter build apk --debug       # debug build (not recommended for distribution)
```

## Phase status

| Phase | Status |
|---|---|
| 1. Setup, architecture, navigation, theme, database | ✅ Done |
| 2. Expense management & custom categories | ✅ Done |
| 3. Monthly budgets & calculations | ✅ Done |
| 4. Dashboard & analytics | ✅ Done |
| 5. Android SMS integration & parsing | ✅ Done |
| 6. Merchant recognition & suggestions | ✅ Done |
| 7. Notifications, tests, optimization | ✅ Done |

Phase 2 added: transaction detail sheet with edit/delete; search across title,
merchant, category, description and notes; filters by type, category, payment
method and date range; this-month/all-time history; four sort modes; category
manager with icon/colour pickers and per-category monthly budgets. Deleting a
category prompts for a reassignment target (or "Uncategorised") and performs
the move + delete in one DB transaction. All filtering/sorting logic is a pure
function with unit tests.

Phase 3 added: dedicated budget editor for overall and category limits,
per-budget carry-forward toggle, month switching, threshold banners at 75%,
90%, 100% and over-budget, and a pure `BudgetCalculator` that resolves carry-in
from the previous month. Spend is joined live from transactions, so budgets
update on every add/edit/delete. Local notifications fire once per threshold
(level stored in preferences) and permission is requested when budget alerts
are enabled in Settings. Budgets can also repeat every month (see
"Recent updates").

Phase 4 added: a pure `AnalyticsCalculator` producing monthly income/expense
series, Monday-based weekly spend, category totals, merchant frequency,
average daily spend and month-over-month change. The Analytics tab now has
selectable ranges (month / 3 / 6 / year / all time / custom), grouped bar charts,
a category pie chart, ranked category and merchant lists, and live budget
utilization. The dashboard gained a six-month spending-trend chart. Chart
axis labels were fixed to display rupee values correctly.

Phase 5 added: `SmsBridge.kt` (MethodChannel + EventChannel, opt-in READ_SMS,
inbox observer, no SMS-send permission) and Dart `SmsChannel`; a data-driven
`SmsParser` with bank/UPI patterns plus generic fallback that ignores OTP,
promotions, balance alerts, failures and reversals, distinguishes
debits/credits/refunds and extracts amount, merchant, reference and date;
`SmsRepository` hashes bodies and stores only extracted fields, deduplicates by
reference/hash, and creates pending transactions. A dedicated permission
explanation screen, review/confirm/change-category/ignore UI, and a
permission-free paste-import fallback were added. The backfill window is
configurable (Settings → Privacy → "SMS backfill window"). Play policy
restrictions are acknowledged in UI and manifest comments.

Merchant→category suggestions use the seeded mapping table; learning from user
confirmations is deferred to Phase 6.

Phase 6 added: improved `MerchantCategorizer` with normalisation, compact and
token-set matching, substring and Levenshtein/token fuzzy matching, and
confidence scoring that prefers learned/user rules and frequently used rules.
User confirmations (review confirm, manual entry with merchant, or assigning a
category to an uncategorised transaction) now write learned mappings. A
Settings → Merchant rules screen lets users add/edit/remove rules and see
source, confidence and use count. Uncategorised transactions can be filtered
and assigned a category from the detail sheet. Uncertain matches still require
explicit confirmation.

Phase 7 added: all four notification types (budget thresholds, newly detected
transactions, previous-month summaries) with separate Android channels,
permission requests tied to each toggle, and once-only deduplication. An
optional privacy lock stores a PIN in the Android keystore via
flutter_secure_storage and gates the whole UI. Ignored/OTP messages are now
discarded entirely — not even a hash is persisted. No financial or SMS data is
ever logged. 52 unit tests cover parsing, categorisation, dedupe keys, money,
filters, budgets, analytics, notifications and PIN rules.
