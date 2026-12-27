#!/usr/bin/env bash
# Master Tester Doctrine — install into a project.
# Run it from the project root: bash <skill>/scripts/install.sh
set -euo pipefail

SKILL_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ "$PWD" == "$SKILL_ROOT" ]]; then
  echo "✗ Run this from your project, not from the skill folder." >&2; exit 2
fi
if [[ ! -f package.json ]]; then
  echo "✗ No package.json in $PWD." >&2; exit 2
fi

echo "Master Tester Doctrine — install into $PWD"
echo "======================================"

echo "--- Dependencies ---"
PACKAGES=(vitest @vitest/coverage-v8 jsdom @testing-library/react @testing-library/dom
  @testing-library/jest-dom msw fast-check @faker-js/faker dependency-cruiser knip @biomejs/biome)
MISSING=()
for pkg in "${PACKAGES[@]}"; do
  if grep -q "\"$pkg\"" package.json; then echo "  ✓ $pkg"; else echo "  + $pkg"; MISSING+=("$pkg"); fi
done
if [[ ${#MISSING[@]} -gt 0 ]]; then
  if   [[ -f pnpm-lock.yaml ]]; then pnpm add -D "${MISSING[@]}"
  elif [[ -f yarn.lock ]];      then yarn add -D "${MISSING[@]}"
  else npm install --save-dev "${MISSING[@]}"; fi
fi

# Copies one file and never overwrites. A missing source stops the script.
place() { # source, target
  if [[ -e "$2" ]]; then echo "  = $2 already exists, left alone"
  else mkdir -p "$(dirname "$2")"; cp "$1" "$2"; echo "  ✓ $2"; fi
}

echo "--- Configs ---"
place "$SKILL_ROOT/configs/vitest.config.ts" vitest.config.ts
place "$SKILL_ROOT/configs/biome.json" biome.json
EXISTING=$(ls .dependency-cruiser.{js,mjs,json} 2>/dev/null || true)
if [[ -n "$EXISTING" ]]; then echo "  = $EXISTING already exists, left alone"
else place "$SKILL_ROOT/configs/dependency-cruiser.config.cjs" .dependency-cruiser.cjs; fi

echo "--- Test utilities ---"
mkdir -p src/__tests__/helpers
for f in "$SKILL_ROOT"/src/{test-utils,factories,mocks}/*.ts; do
  place "$f" "src/${f#"$SKILL_ROOT"/src/}"
done

if [[ -e vitest.setup.ts ]]; then
  echo "  = vitest.setup.ts already exists, left alone"
else
  cat > vitest.setup.ts <<'SETUPEOF'
import '@testing-library/jest-dom/vitest';
import { server } from '@/mocks/server';
import { cleanup } from '@testing-library/react';

beforeAll(() => server.listen({ onUnhandledRequest: 'error' }));
afterEach(() => {
  server.resetHandlers();
  cleanup();
});
afterAll(() => server.close());
SETUPEOF
  echo "  ✓ vitest.setup.ts"
fi

echo "======================================"
echo "Done. src/factories/project.ts and src/mocks/handlers.ts are examples: adapt them to your own types."
echo "Next: bash $SKILL_ROOT/scripts/verify.sh"
