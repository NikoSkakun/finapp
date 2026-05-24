# Finapp

Personal finance manager built with Flutter. Track accounts, log
transactions, set budgets, and **drag accounts onto categories** to
record spending in a single gesture.

## Highlights

- **Drag-to-spend** screen — drop an account "coin" on a category to log
  an expense; drop on another account to record a transfer.
- Accounts with multi-currency support, opening balances, and live
  balance calculation from transactions.
- Expense / income categories with custom icons and colors.
- Monthly budgets with progress bars.
- Stats screen with a donut chart and per-category breakdown.
- Material 3 design, light + dark themes, system font (Inter via
  google_fonts).
- Local-only storage (sqflite) — no account, no network calls.

## Stack

- Flutter (>= 3.19)
- Riverpod (manual providers, no codegen)
- sqflite, path_provider
- go_router, fl_chart, intl, uuid, google_fonts

## Getting started

```bash
# One-time: generate ios/ and android/ scaffolding, fetch deps
./scripts/bootstrap.sh

# Run on a connected device or simulator
flutter run
```

> The repo intentionally does not commit the native `ios/` and
> `android/` folders. `bootstrap.sh` runs `flutter create` with
> `--no-overwrite` so it only fills in what's missing.

## Project layout

```
lib/
  main.dart                 # entry, opens db, seeds, runs app
  app.dart                  # MaterialApp.router shell
  router.dart               # go_router config
  theme/app_theme.dart      # Material 3 theme (seed, dark/light)
  models/                   # Account, Category, Tx, Budget
  data/
    db/app_database.dart    # sqflite schema + opener
    repositories/           # one per entity
    seed.dart               # first-run seed data
  state/providers.dart      # Riverpod providers
  screens/
    shell_screen.dart       # bottom-nav shell
    dashboard_screen.dart   # home
    transactions_screen.dart
    spend_drag_screen.dart  # ← the drag-to-spend screen
    stats_screen.dart
    accounts_screen.dart
    add_transaction_screen.dart
    categories_screen.dart
    budgets_screen.dart
    settings_screen.dart
  widgets/                  # AccountCard, TransactionTile, MonthSwitcher
  utils/                    # formatters, icons
test/                       # unit tests
.github/workflows/          # CI + TestFlight
scripts/bootstrap.sh        # one-shot platform-folder generator
```

## CI

`.github/workflows/ci.yaml` runs `flutter analyze` and `flutter test`
on every PR.

`.github/workflows/testflight.yaml` builds an iOS IPA and uploads to
TestFlight via fastlane on pushes to `main`. See [TestFlight setup](#testflight-setup).

## TestFlight setup

You need to populate the following GitHub Actions secrets (Settings →
Secrets and variables → Actions):

| Secret | What it is |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID from App Store Connect → Users and Access → Keys |
| `APP_STORE_CONNECT_API_ISSUER_ID` | Issuer ID from the same page |
| `APP_STORE_CONNECT_API_KEY_BASE64` | The `.p8` key file, base64-encoded |
| `MATCH_PASSWORD` | Encryption passphrase for the fastlane match repo |
| `MATCH_GIT_URL` | URL to the private repo holding match certificates |
| `MATCH_GIT_BASIC_AUTHORIZATION` | base64 of `username:personal_access_token` for the match repo |
| `KEYCHAIN_PASSWORD` | Any random string, used to unlock a temp keychain |

Run `bundle exec fastlane match appstore` once locally to seed the
match repo before the first CI run.

## Roadmap

- Recurring transactions
- CSV import / export
- iCloud / Drive backup
- Splitting transactions across categories
- Search & filters on Activity

## License

MIT — see `LICENSE`.
