# CLAUDE.md

Guidance for Claude Code working in this repo.

`finapp-ios` is a native **SwiftUI** iPhone port of the Flutter personal-finance
app `finapp` (accounts, transactions, categories, budgets, stats, and the
signature drag-to-spend screen). Min deployment target **iOS 17.0**.

## Build / iterate

There is **no dependency manager**: the app builds with a single `swiftc`
invocation over every file in `Finapp/`, using system frameworks only
(SwiftUI, `SQLite3`, UIKit). **Do not add Swift Package Manager dependencies** —
the IPA build compiles one module with no package resolution.

```bash
# fast whole-module type-check
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
xcrun -sdk iphoneos swiftc -typecheck -swift-version 5 -target arm64-apple-ios17.0 -sdk "$SDK" $(find Finapp -name '*.swift')

python3 tools/make_xcodeproj.py                       # regenerate Finapp.xcodeproj after adding files
tools/ota/build_ipa.sh                                # build .app / signed .ipa
OTA_MINT_ARGS="--udid <udid>" tools/ota/deploy-ota.sh # mint profile → signed IPA → tailscale serve
```

## Architecture

`UI` → `Store` (`AppState`) → `Data` (repositories) → `Models`.

- **`AppState`** is the single `@MainActor ObservableObject`. It loads accounts,
  categories, transactions, budgets and balances, and every mutation goes through
  it followed by `reloadAll()`, so views refresh. It also owns `selectedMonth`,
  which the dashboard / stats / budgets screens share.
- **Balances are computed in SQL** (`AccountRepository.balances()`), ported
  verbatim from the Dart repository: opening + income − expense − transfers out
  + transfers in. Don't recompute them ad hoc in views.
- **`Tx.amount` is always positive** — the sign comes from `Tx.type`. Preserve
  that invariant; `signedAmount` derives the effect on the owning account.
- Colours are stored as **32-bit ARGB ints** (as in the Flutter app) and rendered
  via `Color(argb:)`. Icons are stored as **string tokens** mapped to SF Symbols
  in `symbolFor(_:)` — keep tokens stable, they live in the database.

### Drag-to-spend (`UI/Spend/SpendDragView.swift`)

The centrepiece. Drop targets (category tiles and account coins) publish their
frames through the `DropFramesKey` preference in the named `"spend"` coordinate
space; the screen collects them and hit-tests the drag location against them.
Dragging is a `LongPressGesture(0.15).sequenced(before: DragGesture)` so a plain
horizontal swipe still scrolls the account strip. A resolved drop becomes a
`PendingDrop`, which presents `AmountSheet`.

### Persistence

`Data/Database.swift` wraps `SQLite3` directly (no ORM), with the **same schema
as the Flutter app** (`accounts`, `categories`, `transactions_t`, `budgets`;
TEXT uuid ids, epoch-millis dates). Adding a column: bump `schemaVersion`, add an
incremental `if version == N` branch in `migrate()`, AND add the column to the
fresh-install `version == 0` block.

## OTA specifics

- Bundle id `com.coloristique.finapp` with its **own explicit App ID** on team
  **GH6HRY4EWZ**. Ad-hoc distribution requires an explicit App ID — a wildcard
  will not install ("integrity could not be verified").
- The ad-hoc profile **must list the target device**, or the install fails with
  the same error. Pass `OTA_MINT_ARGS="--udid <udid>"`.
- Signing assets come from the `namapi` repo via `NAMAPI_TOOLS`. Transport is
  `tailscale serve` (one slot per Mac — deploying replaces another app's page).
  Loopback port **8478** (eng uses 8477, namapi 8378).

## Localization

The app is **Ukrainian by default**, with English selectable in Settings. There
is no `.lproj`/`Localizable.strings` — the `swiftc` build has no resource
pipeline and the language is an explicit in-app setting, so both translations sit
inline at the usage site via `Loc.s("український", "english")` (Ukrainian first).
`AppState.language` is `@Published` and mirrors into `Loc.lang`, so flipping it
re-renders every observing view. `Fmt` formatters read `Loc.locale`, and
`Lang.defaultCurrency` proposes UAH/USD for new accounts. When adding UI text,
always wrap it in `Loc.s`.

**There is no seed data** — the app starts empty by design (`Seed.swift` was
removed). Screens that need accounts or categories show a guiding empty state,
and `InstructionsView` is presented on first launch (`hasSeenInstructions`).

## Conventions

- Commits: Conventional Commits (`feat(spend):`, `fix(stats):`).
- Keep behaviour faithful to the Flutter original; when in doubt read
  `../lib/` (models, repositories, screens) on the app branch.
