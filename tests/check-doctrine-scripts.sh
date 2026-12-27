#!/usr/bin/env bash
# Runs the skill's scripts in throwaway projects. npm and npx are stand-ins:
# nothing is installed, and depcruise, knip and tsc are not run for real.
# Usage: check.sh <skill folder>
S="$(cd "$1" && pwd)/scripts"; W=$(mktemp -d); mkdir "$W/bin"
printf '#!/bin/sh\nexit 0\n' > "$W/bin/npm"; cp "$W/bin/npm" "$W/bin/pnpm"
cat > "$W/bin/npx" <<'X'
#!/bin/sh
f=$(echo "$*" | sed -n 's/.*--config \([^ ]*\).*/\1/p')
[ -z "$f" ] || [ -f "$f" ] || { echo "cannot open $f" >&2; exit 1; }
X
chmod +x "$W"/bin/*; export PATH="$W/bin:$PATH" MASTER_TESTER_SKILL_DIR="$W/skillhome"
n=0; bad=0
t() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1 (wanted $2, got $3)"; bad=$((bad+1)); fi; }
proj() { rm -rf "$W/p"; mkdir -p "$W/p/src" "$W/p/tests"; cd "$W/p"; echo '{"name":"p"}' > package.json
  echo 'export const a = 1' > src/a.ts; printf "it('adds', () => {\n  expect(1).toBe(1);\n});\n" > tests/a.test.ts; }
run() { out=$("$@" 2>&1); rc=$?; }
proj; [ -f "$S/../configs/.dependency-cruiser.js" ] && cp -r "$S/../configs" . # give the old gate the path it looks for
run bash "$S/ci-gate.sh"; t "clean project passes the CI gate" 0 $rc
run bash "$S/test-quality-check.sh"; t "clean project finishes the quality check" 0 $rc
echo 'const x = {} as any;' >> tests/a.test.ts; run bash "$S/ci-gate.sh"; t "'as any' in a test fails the gate" 1 $rc
case "$out" in *a.test.ts*) r=yes;; *) r=no;; esac; t "the gate names the file" yes $r
proj; echo '// @ts-ignore' >> src/a.ts; run bash "$S/ci-gate.sh"; case "$out" in *"CI gate"*"a.ts"*|*"CI Gate"*"a.ts"*) r=yes;; *) r=no;; esac; t "@ts-ignore is reported" yes $r
proj; echo "vi.mock('axios')" >> tests/a.test.ts; run bash "$S/ci-gate.sh"; case "$out" in *"axios')"*) r=yes;; *) r=no;; esac; t "a direct axios mock is reported" yes $r
proj; rm -r src tests; run bash "$S/ci-gate.sh"; case "$out" in *"project root"*) r=yes;; *) r=no;; esac; t "wrong folder is refused with a reason" yes $r
proj; run bash "$S/install.sh"; t "install finishes" 0 $rc
for f in vitest.config.ts biome.json src/test-utils/strict-mock.ts src/mocks/server.ts src/factories/project.ts; do t "install places $f" yes "$([ -f $f ] && echo yes || echo no)"; done
t "install places a dependency-cruiser config" 1 "$(ls .dependency-cruiser.* 2>/dev/null | wc -l | tr -d ' ')"
echo mine > biome.json; run bash "$S/install.sh"; t "a second install leaves your file alone" mine "$(cat biome.json)"
rm vitest.config.ts; run bash "$S/verify.sh"; t "verify exits 1 when a file is missing" 1 $rc
echo "$((n-bad)) of $n pass"; rm -rf "$W"
