#!/usr/bin/env bash
# The app checks, on your own Mac: code generation, analysis, format and tests, for the packages
# changed since main and the ones that use them. `./check.sh all` checks every package.
# GitHub does not run these on a pull request, so run this before merging.
set -euo pipefail
cd "$(dirname "$0")"

DART="dart"
command -v fvm >/dev/null && DART="fvm dart"

git fetch -q origin main || echo "Could not reach GitHub, comparing with the last main fetched."
behind=$(git rev-list --count HEAD..origin/main)
[ "$behind" = 0 ] || echo "This branch misses $behind commits from main; merge main first to test the real result."

# Committed or not, new files too.
changed=$(git diff --name-only "$(git merge-base origin/main HEAD)"; git ls-files --others --exclude-standard)
touches() { grep -qE "^($1)" <<<"$changed"; }

packages=""
if [ "${1:-}" = all ] ||
  touches 'packages/|pubspec\.|\.fvmrc|analysis_options\.yaml|check\.sh|supabase/tests/pricing_cases\.json'; then
  packages="mapalus_flutter_commons,mapalus,mapalus_partner,super_admin"
else
  # The customer app's whole-order test runs the partner app.
  if touches 'apps/mapalus_partner/'; then packages="mapalus,mapalus_partner"
  elif touches 'apps/mapalus/'; then packages="mapalus"; fi
  if touches 'apps/super_admin/'; then packages="${packages:+$packages,}super_admin"; fi
fi
if [ -z "$packages" ]; then
  echo "No app code changed, nothing to check."
  exit 0
fi

echo "Checking $packages"
$DART run melos run gen
export MELOS_PACKAGES="$packages"
$DART run melos run format
$DART run melos run analyze &
analyze=$!
$DART run melos run test || { wait $analyze || true; echo "Tests failed."; exit 1; }
wait $analyze || { echo "Analysis failed."; exit 1; }
echo "All app checks passed: $packages"
