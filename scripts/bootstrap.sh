#!/usr/bin/env bash
# Generate native platform folders (ios/, android/, etc.) and pull deps.
# Run this once after checking out the repo on a machine with Flutter installed.
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK not found. Install from https://docs.flutter.dev/get-started/install" >&2
  exit 1
fi

flutter --version

# Re-create platform folders without overwriting lib/, pubspec.yaml, etc.
flutter create \
  --project-name finapp \
  --org com.finapp \
  --platforms=ios,android \
  --no-overwrite \
  .

flutter pub get

echo "Bootstrap complete. Open with: flutter run"
