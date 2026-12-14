# Vaultly

A private, offline-first personal expense & budget tracker for Android in India.

## Features

- **Transactions**: add/edit/delete with search, filters (type, category,
  payment method, date range), four sort modes, and optional titles
  (auto-filled from merchant -> category -> "Expense"/"Income").
- **Categories**: default + custom categories with icon/colour pickers,
  safe deletion with reassignment.
- **Budgets**: overall and per-category monthly budgets with carry-forward,
  threshold warnings (75% / 90% / 100% / over), "use every month" recurring
  templates, and a month-by-month budget/spend/remaining history.
- **Dashboard & analytics**: balance hero, quick stats, spending-trend
  chart (spent vs earned), category breakdown, and an Analytics tab with
  real DB-backed metrics (ranges, grouped bars, pie, top categories/merchants,
  MoM change).
- **SMS detection (opt-in)**: Kotlin bridge with live inbox observation;
  parses bank/UPI patterns plus a generic fallback; ignores OTP, promo,
  failed, reversal and balance-only messages; dedupes by body hash; stores
  only extracted fields (never the message text).
- **Merchant recognition**: seeded + learned merchant->category rules with
  confidence scoring; uncertain matches require explicit confirmation.
- **Notifications**: budget thresholds, newly detected transactions,
  monthly summaries; separate Android channels.
- **Settings**: theme, notification toggles, SMS tracking (opt-in, with
  permission explanation screen), configurable SMS backfill window, privacy
  lock (PIN in the Android keystore), import SMS manually (permission-free),
  and bank accounts (add/remove banks with name + current balance).

## Screenshots

| Home | Transactions |
| --- | --- |
| <img src="docs/screenshots/home.jpeg" alt="Home dashboard" width="260"> | <img src="docs/screenshots/transactions.jpeg" alt="Transactions screen" width="260"> |

| Budgets | Analytics |
| --- | --- |
| <img src="docs/screenshots/budgets.jpeg" alt="Budgets screen" width="260"> | <img src="docs/screenshots/analytics.jpeg" alt="Analytics screen" width="260"> |

| Settings | |
| --- | --- |
| <img src="docs/screenshots/settings.jpeg" alt="Settings screen" width="260"> | |

## Tech stack

Flutter 3.35 + Riverpod 3, Drift (SQLite), fl_chart, flutter_local_notifications,
flutter_secure_storage, intl.

## Verification

```bash
flutter analyze   # 0 issues
flutter test      # 53 tests
```

Release APKs (per-ABI) are built with `flutter build apk --release --split-per-abi`.
