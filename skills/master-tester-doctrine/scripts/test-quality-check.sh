#!/usr/bin/env bash
# Master Tester Doctrine — Test Quality Check
# Analyses existing test suite for doctrine violations.
# Run it from the project root: bash <skill>/scripts/test-quality-check.sh
set -euo pipefail

DIRS=()
for d in src tests; do [[ -d "$d" ]] && DIRS+=("$d"); done
if [[ ${#DIRS[@]} -eq 0 ]]; then
  echo "✗ No src/ or tests/ here. Run this from the project root." >&2
  exit 2
fi

# grep exits 1 when it finds nothing; that is a normal result here.
none_ok() { "$@" || [[ $? -eq 1 ]]; }

echo "Master Tester Doctrine — Quality Check"
echo "======================================="
echo ""

# Count tests
TOTAL_TESTS=$(none_ok grep -rnE "\b(it|test)(\.[a-z]+)*\(" --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | wc -l)
echo "Total tests found: $TOTAL_TESTS"
echo ""

# 1. Tautological tests
echo "--- Tautological Tests ---"
TAUT=$(none_ok grep -rn "expect(typeof\|expect(true).toBe(true)\|expect(2+2)" --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | wc -l)
[ "$TAUT" -gt 0 ] && echo "  ⚠ $TAUT potential tautological tests" || echo "  ✓ None found"

# 2. Over-mocking
echo "--- Over-Mocking ---"
OVERMOCK=$(none_ok grep -rn "vi\.fn()" --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | none_ok grep -v "vi\.fn().*mock\|vi\.mocked" | wc -l)
[ "$OVERMOCK" -gt 10 ] && echo "  ⚠ $OVERMOCK vi.fn() usages — review for over-mocking" || echo "  ✓ Acceptable mock count"

# 3. Shared state (beforeEach outside describe)
echo "--- Shared State ---"
SHARED=$(none_ok grep -rn "^let \|^var \|^const " --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | none_ok grep -v "beforeEach\|afterEach\|describe\|it(" | sed -n 1,10p)
if [ -n "$SHARED" ]; then
  printf "  ⚠ Module-level shared variables detected:\n%s\n" "$SHARED"
else
  echo "  ✓ No shared state"
fi

# 4. Real timers
echo "--- Time Control ---"
REAL_TIMERS=$(none_ok grep -rn "setTimeout\|setInterval" --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | none_ok grep -v "vi\.\|mock\|//" | wc -l)
[ "$REAL_TIMERS" -gt 0 ] && echo "  ⚠ $REAL_TIMERS real timer usages — use vi.useFakeTimers()" || echo "  ✓ No real timers"

# 5. Implementation-coupled tests
echo "--- Implementation Coupling ---"
IMPL=$(none_ok grep -rn "\.state\.\|\.props\.\|\.instance\." --include="*.test.*" --include="*.spec.*" "${DIRS[@]}" | wc -l)
[ "$IMPL" -gt 0 ] && echo "  ⚠ $IMPL tests accessing internal state — test behaviour, not implementation" || echo "  ✓ No implementation coupling"

echo ""
echo "======================================="
echo "Quality check complete on $TOTAL_TESTS tests."
echo "Review warnings above. Fix doctrine violations before deployment."
