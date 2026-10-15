#!/usr/bin/env bash
set -euo pipefail

# The same Flutter release as the existing local project.
flutter_version='3.44.8'
flutter_revision='058e0af2c2b57e369d905a03ac9748b0ebf543c6'
flutter_sdk="${TMPDIR:-/tmp}/optiq-flutter-${flutter_version}"

if [[ ! "${API_BASE_URL:-}" =~ ^https://[^/?#]+/api/accounts/?$ ]]; then
  echo 'Set API_BASE_URL to https://YOUR-BACKEND.onrender.com/api/accounts in the Static Site environment.' >&2
  exit 1
fi

if [[ ! -d "${flutter_sdk}/.git" ]]; then
  git clone --depth 1 --branch "${flutter_version}" https://github.com/flutter/flutter.git "${flutter_sdk}"
fi
if [[ "$(git -C "${flutter_sdk}" rev-parse HEAD)" != "${flutter_revision}" ]]; then
  echo 'Unexpected cached Flutter revision. Use Clear build cache & deploy.' >&2
  exit 1
fi

export FLUTTER_SUPPRESS_ANALYTICS=true
"${flutter_sdk}/bin/flutter" config --no-analytics
"${flutter_sdk}/bin/flutter" precache --web
"${flutter_sdk}/bin/flutter" pub get
"${flutter_sdk}/bin/flutter" build web --release --no-pub --dart-define="API_BASE_URL=${API_BASE_URL%/}"
