#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export PUB_HOSTED_URL=https://pub.dev
export DART_SUPPRESS_ANALYTICS=true

python3 -m venv "$work/venv"
"$work/venv/bin/pip" install --disable-pip-version-check --require-hashes \
  --only-binary=:all: --no-deps -r "$root/tools/openapi-generator.txt"
generator="$work/venv/bin/openapi-generator-cli"
test "$("$generator" version)" = 7.28.0
"$generator" validate -i "$root/contracts/openapi.json"
"$generator" generate -i "$root/contracts/openapi.json" \
  -g dart-dio -o "$work/sdk" \
  --global-property apiDocs=false,modelDocs=false,apiTests=false,modelTests=false \
  --additional-properties hideGenerationTimestamp=true,pubName=gr8_api_client

cd "$work/sdk"
cp "$root/contracts/sdk.pubspec.lock" pubspec.lock
dart pub get --enforce-lockfile
dart run build_runner build
printf 'analyzer:\n  errors:\n    unused_import: info\n' > analysis_options.yaml
mkdir -p bin
cp "$root/tools/sdk_probe.dart" bin/contract_probe.dart
dart analyze --fatal-warnings lib
dart analyze --fatal-infos bin
dart compile exe bin/contract_probe.dart -o "$work/contract-probe"
"$work/contract-probe"
cmp pubspec.lock "$root/contracts/sdk.pubspec.lock"

# Preparation output is generated from the public contract only.
if [ "$#" -eq 1 ]; then
  mkdir -p "$1"
  cp -R lib pubspec.yaml "$1/"
fi
