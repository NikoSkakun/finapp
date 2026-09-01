# finapp (iOS) — native personal finance tracker

A native **SwiftUI** iPhone port of the Flutter [`finapp`](https://github.com/NikoSkakun/finapp).
Track accounts, log transactions, set budgets — and **drag an account onto a
category** to record spending in a single gesture.

## Features

- **Drag-to-spend** — press an account "coin" in the bottom strip and drag it
  onto a category to log an expense (or income, for an income category); drop it
  on another account to record a transfer. Targets highlight as you hover, with
  haptics, then an amount sheet confirms.
- **Accounts** with type, currency, opening balance, colour/icon, and **live
  balances** (opening + income − expense − transfers out + transfers in) computed
  by the same SQL as the original.
- **Activity** — the full ledger grouped by day (Today / Yesterday / weekday /
  date), filterable by type, swipe to delete.
- **Stats** — a natively drawn donut of the month's spending with a
  per-category breakdown and share bars.
- **Budgets** — monthly limits per category with progress and over-budget state.
- **Categories** — expense/income, custom icon and colour.
- **Starts completely empty** — no sample data. A first-launch **instructions**
  screen walks through creating accounts, categories and the drag gesture; it is
  available any time from Settings → *How it works*.
- **Ukrainian and English**, Ukrainian by default. Switch in Settings → Language;
  dates, number formats and the proposed currency for new accounts follow.
- Local-only storage. No account, no network calls.

## Stack

| Concern | Choice |
|---|---|
| UI | **SwiftUI** |
| Persistence | **raw `SQLite3`** (system library, no ORM) — same schema as the Flutter app |
| Charts | hand-drawn SwiftUI `Shape` (no chart dependency) |

No third-party Swift packages — only system frameworks — so the whole app builds
with a single `swiftc` invocation. Minimum deployment target **iOS 17.0**.

## Build & deploy (OTA)

Signing and delivery mirror the `eng-ios` / `namapi` pipeline: an **ad-hoc**
build served over `tailscale serve` on the private tailnet.

```bash
# Build a signed IPA, mint the ad-hoc profile, serve the install page, then open
# the printed https://<host>.ts.net/ URL in Safari on the registered iPhone:
OTA_MINT_ARGS="--udid <device-udid>" tools/ota/deploy-ota.sh

tools/ota/deploy-ota.sh --status    # show the current serve config
tools/ota/deploy-ota.sh --stop      # stop serving
tools/ota/build_ipa.sh              # build only (unsigned unless SIGN_IDENTITY/PROFILE set)
```

The bundle id is `com.coloristique.finapp` (its own explicit App ID — ad-hoc
distribution requires one; a wildcard App ID will not install). Signing reuses
the machine's `Apple Distribution (GH6HRY4EWZ)` identity and the ASC API key
from the `namapi` repo via `NAMAPI_TOOLS`.

> The Mac has a single `tailscale serve` slot, so deploying this replaces
> whatever install page was being served (e.g. eng's). Re-run that app's deploy
> script to bring its page back.

### Type-check / iterate

```bash
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcrun -sdk iphoneos swiftc -typecheck -swift-version 5 \
  -target arm64-apple-ios17.0 -sdk "$SDK" $(find Finapp -name '*.swift')

python3 tools/make_xcodeproj.py     # regenerate Finapp.xcodeproj (Xcode 15 compatible)
```

## Project layout

```
Finapp/
  App.swift                  @main SwiftUI app
  Models/                    Account, Category, Tx, Budget · formatting, icons
                             Localization.swift — Lang + Loc.s(uk:en:)
  Data/                      Database (raw SQLite) · repositories
  Store/AppState.swift       the single ObservableObject source of truth
  UI/
    RootView.swift           5-tab shell + add FAB
    Spend/                   the drag-to-spend screen + amount sheet
    Dashboard/ Transactions/ Stats/ Accounts/ Categories/ Budgets/ Settings/
    Components.swift         account coin, category tile, month switcher, ledger row
    InstructionsView.swift   first-launch / help walkthrough
tools/ota/                   build_ipa.sh · mint_ota_profile.py · deploy-ota.sh
```
