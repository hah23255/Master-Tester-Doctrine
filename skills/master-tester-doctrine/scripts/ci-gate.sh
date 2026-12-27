#!/usr/bin/env bash
# Master Tester Doctrine — CI gate. Fails on any doctrine violation.
# Run it from the project root: bash <skill>/scripts/ci-gate.sh
set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

DIRS=()
for d in src tests; do [[ -d "$d" ]] && DIRS+=("$d"); done
if [[ ${#DIRS[@]} -eq 0 ]]; then
  echo "✗ No src/ or tests/ here. Run the gate from the project root." >&2
  exit 2
fi

# grep exits 1 when it finds nothing; that is a pass here. 2 is a real error.
scan() {
  local rc=0
  grep -rnE "$@" || rc=$?
  [[ $rc -le 1 ]] || { echo "✗ grep failed (exit $rc)" >&2; exit 2; }
}
TESTS=(--include='*.test.*' --include='*.spec.*')

VIOLATIONS=0
check() { # title, matches
  local title="$1" found="$2"
  echo "--- $title ---"
  if [[ -n "$found" ]]; then
    echo "✗ $(printf '%s\n' "$found" | wc -l | tr -d ' ') found:"
    printf '%s\n' "$found"
    VIOLATIONS=$((VIOLATIONS + 1))
  else
    echo "✓ none"
  fi
}

echo "Master Tester Doctrine — CI gate"
echo "================================="

FOUND=$(scan '\bas any\b' "${TESTS[@]}" "${DIRS[@]}")
check "'as any' in tests" "$FOUND"

FOUND=$(scan '@ts-ignore' --include='*.ts' --include='*.tsx' "${DIRS[@]}")
check "@ts-ignore (use @ts-expect-error with a reason)" "$FOUND"

FOUND=$(scan "vi\.fn\(\).*fetch|(vi|jest)\.mock\(['\"]axios['\"]" "${TESTS[@]}" "${DIRS[@]}")
check "fetch or axios mocked directly (use MSW)" "$FOUND"

echo "--- Architecture rules (dependency-cruiser) ---"
CRUISE_CONFIG=""
for c in .dependency-cruiser.{cjs,js,mjs,json} "$SKILL_ROOT/configs/dependency-cruiser.config.cjs"; do
  [[ -f "$c" ]] && { CRUISE_CONFIG="$c"; break; }
done
if [[ ! -d src ]]; then
  echo "✗ No src/ to check"; VIOLATIONS=$((VIOLATIONS + 1))
elif npx --no-install depcruise src --config "$CRUISE_CONFIG"; then
  echo "✓ passed ($CRUISE_CONFIG)"
else
  echo "✗ failed, or dependency-cruiser is not installed ($CRUISE_CONFIG)"
  VIOLATIONS=$((VIOLATIONS + 1))
fi

echo "--- Skipped tests (warning) ---"
SKIPS=$(scan '\.skip\b' "${TESTS[@]}" "${DIRS[@]}")
if [[ -n "$SKIPS" ]]; then
  echo "⚠ Each needs a reason, a ticket, an owner and a date:"
  printf '%s\n' "$SKIPS"
else
  echo "✓ none"
fi

echo "--- Dead code (warning) ---"
npx --no-install knip && echo "✓ none" || echo "⚠ knip reported issues, or is not installed. Read the lines above."

echo "================================="
if [[ $VIOLATIONS -eq 0 ]]; then
  echo "✓ CI gate passed."
else
  echo "✗ $VIOLATIONS check(s) failed. Fix before merging."
  exit 1
fi
