# CI/CD — TestFlight Deployment

Automated iOS builds run on GitHub Actions and upload to TestFlight via Fastlane.
Every push to `main` (or a manual trigger) produces a signed `.ipa`, uploads it to
TestFlight, and distributes it to the internal **Dev** group.

This is the same pipeline used by [planom](https://github.com/nikoskakun/planom),
adapted for finapp:

- **Code signing** uses [fastlane match](https://docs.fastlane.tools/actions/match/).
  Certificates and provisioning profiles are stored encrypted in the private repo
  `nikoskakun/ios-certificates` (shared with planom) and fetched/created on every run.
- The native `ios/` folder is **not committed** — only a customized `ios/Podfile`.
  The workflow regenerates the Runner project with `flutter create --no-overwrite`,
  producing bundle id **`app.finapp`** (`--org app --project-name finapp`).

---

## Table of contents

1. [Workflows](#1-workflows)
2. [App Store Connect prerequisites](#2-app-store-connect-prerequisites)
3. [Generate the App Store Connect API Key](#3-generate-the-app-store-connect-api-key)
4. [Encode the .p8 key for GitHub Secrets](#4-encode-the-p8-key-for-github-secrets)
5. [GitHub Actions secrets](#5-github-actions-secrets)
6. [Trigger the first build](#6-trigger-the-first-build)
7. [Troubleshooting](#7-troubleshooting)

---

## 1. Workflows

| File | Trigger | What it does |
|------|---------|--------------|
| `.github/workflows/ci.yaml` | every PR + push to `main` | `flutter analyze` + `flutter test` |
| `.github/workflows/testflight.yml` | push to `main`, manual | Builds + signs the iOS IPA and uploads to TestFlight |
| `.github/workflows/macos-release.yml` | tags `v*`, manual | Builds an unsigned macOS `.app` and uploads it as a workflow artifact |

---

## 2. App Store Connect prerequisites

Before the first run, make sure that on the Apple side:

1. An app record exists in **App Store Connect** with bundle id **`app.finapp`**.
2. The App ID `app.finapp` is registered under the **`GH6HRY4EWZ`** developer team
   (the same team as planom). `match` will create the `appstore` provisioning
   profile (`match AppStore app.finapp`) automatically on the first run, but the
   App ID itself must exist.
3. A TestFlight internal tester group named **`Dev`** exists (optional — if it is
   missing the build still uploads, it just won't be auto-distributed).

> **First run / new bundle id:** the `Fastfile` calls `match` in read-write mode, so
> the first CI run can generate the new `app.finapp` profile into the shared
> certificates repo. If you prefer to seed it from your Mac first, run
> `bundle exec fastlane match appstore` locally once.

---

## 3. Generate the App Store Connect API Key

1. Open **App Store Connect → Users and Access → Integrations → App Store Connect API**
   ( https://appstoreconnect.apple.com/access/integrations/api ).
2. Click **"+"**, name it (e.g. `GitHub Actions`), role **App Manager**.
3. Download the `.p8` file **immediately** — Apple shows it only once.
4. Note the **Key ID** (10 chars) and the **Issuer ID** (UUID at the top of the page).

> If you already created this key for planom, you can reuse the exact same key,
> Key ID, and Issuer ID — the API key is account-wide, not per-app.

---

## 4. Encode the .p8 key for GitHub Secrets

GitHub Secrets can't store multi-line values reliably, so the `.p8` content is
stored as a single line with literal `\n` sequences:

```bash
# macOS
cat AuthKey_YOURKEYID.p8 | awk 'NF {printf "%s\\n", $0}' | pbcopy
```

Paste the clipboard as the value of `APP_STORE_CONNECT_API_KEY_CONTENT`.

---

## 5. GitHub Actions secrets

Add these under **Settings → Secrets and variables → Actions → New repository secret**.
If you reuse planom's Apple account and certificates repo, every value is identical
to planom's — you can copy them straight over.

| Secret | Required | Value |
|--------|----------|-------|
| `APP_STORE_CONNECT_API_KEY_ID` | ✅ | Key ID from step 3 |
| `APP_STORE_CONNECT_API_KEY_ISSUER_ID` | ✅ | Issuer ID from step 3 |
| `APP_STORE_CONNECT_API_KEY_CONTENT` | ✅ | Single-line `.p8` content from step 4 |
| `MATCH_PASSWORD` | ✅ | Passphrase that encrypts the `ios-certificates` match repo (same as planom) |
| `MATCH_GITHUB_TOKEN` | ✅ | GitHub PAT with read access to `nikoskakun/ios-certificates` |
| `MATCH_REPOSITORY` | ⬜ optional | `nikoskakun/ios-certificates` (passed through for parity; repo URL is hardcoded in the Fastfile) |
| `MATCH_GITHUB_USER` | ⬜ optional | Your GitHub username (passed through for parity) |

See `.env.example` for the same list with inline descriptions.

---

## 6. Trigger the first build

**Automatic:** push any commit to `main`.

**Manual:** Actions tab → **TestFlight** workflow → **Run workflow** → branch `main`.

A cold run takes ~15–20 min (~8–10 min with warm caches). After success the build
appears in App Store Connect under **TestFlight → Builds** within a few minutes.

---

## 7. Troubleshooting

**`No profiles for 'app.finapp' were found`**
→ The App ID `app.finapp` isn't registered yet, or `match` ran read-only. Make sure
  the app record / App ID exists (see §2), then re-run.

**`Could not find app app.finapp`**
→ The TestFlight upload step couldn't locate the app record in App Store Connect.
  Create the app with bundle id `app.finapp` first.

**`The provided API key does not have permission`**
→ The API key role must be **App Manager** or **Admin**.

**`Authentication failed` cloning the certificates repo**
→ `MATCH_GITHUB_TOKEN` is missing/expired or lacks read access to
  `nikoskakun/ios-certificates`.

**`Invalid MATCH_PASSWORD` / decryption failure**
→ The passphrase must match the one used to create the match repo (planom's value).

**Build number conflict on TestFlight**
→ The pipeline stamps the build number with a timestamp (`YYYYMMDDHHmmSS`); the
  `concurrency` key prevents overlapping runs, so conflicts shouldn't occur.
