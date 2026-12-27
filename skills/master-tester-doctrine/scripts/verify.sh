#!/usr/bin/env bash
# Master Tester Doctrine — verify the skill, and the project it was installed into.
# From a project root it checks both; from anywhere else only the skill.
set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0
pass() { echo "  ✓ $1"; PASS=$((PASS+1)); }
fail() { echo "  ✗ $1"; FAIL=$((FAIL+1)); }
need() { if [[ -f "$1/$2" ]]; then pass "$2"; else fail "$2 missing"; fi; }

echo "--- Skill: $SKILL_ROOT ---"
for f in SKILL.md SOUL.md AGENTS.md README.md CHANGELOG.md LICENSE \
  doctrine/{INDEX,MASTER-TESTER-DOCTRINE,oath-of-the-master-tester,unit-testing-rule-book}.md \
  doctrine/{modern-ts-testers-guideline,expanded-modern-ts-testers-guideline,vanguard-of-ts-testing}.md \
  references/{zero-trust-protocol,golden-rules,anti-patterns,advanced-patterns,workflow-example}.md \
  src/factories/project.ts src/mocks/{handlers,server}.ts \
  src/test-utils/{strict-mock,deferred,flush-promises}.ts src/subagent-prompt.md \
  configs/{vitest.config.ts,dependency-cruiser.config.cjs,biome.json} \
  scripts/{install,verify,ci-gate,test-quality-check}.sh; do
  need "$SKILL_ROOT" "$f"
done

if [[ -f package.json && "$PWD" != "$SKILL_ROOT" ]]; then
  echo "--- Project: $PWD ---"
  for f in vitest.config.ts vitest.setup.ts biome.json src/mocks/server.ts src/test-utils/strict-mock.ts; do need "$PWD" "$f"; done
  if ls .dependency-cruiser.{cjs,js,mjs,json} >/dev/null 2>&1; then pass "dependency-cruiser config"
  else fail "dependency-cruiser config missing"; fi
  for pkg in vitest msw fast-check @faker-js/faker dependency-cruiser; do
    if grep -q "\"$pkg\"" package.json; then pass "$pkg"; else fail "$pkg not in package.json: run install.sh"; fi
  done
  if [[ -f tsconfig.json ]]; then
    if npx --no-install tsc --noEmit; then pass "TypeScript compiles"; else fail "TypeScript errors"; fi
  fi
fi

echo "======================================"
echo "Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
