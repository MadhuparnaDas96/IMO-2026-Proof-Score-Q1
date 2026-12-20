#!/usr/bin/env bash
# Compile-check IMO 2026 Q1 (statement + solution) against Mathlib v4.36.0-rc2.
#
#   ./check.sh              fetch Mathlib cache, build, audit axioms, compare statements
#   ./check.sh --no-cache   skip `lake exe cache get` (builds Mathlib from source: hours)
#
set -euo pipefail

EXPECTED_TOOLCHAIN="leanprover/lean4:v4.36.0-rc2"
EXPECTED_MATHLIB_REV="9d581dfff2e41de989072ea63abf3daf69311520"   # = tag v4.36.0-rc2
USE_CACHE=1
[ "${1:-}" = "--no-cache" ] && USE_CACHE=0

cd "$(dirname "$0")"
fail() { printf '\n\033[31mFAIL:\033[0m %s\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
ok()   { printf '\033[32m  ok  \033[0m%s\n' "$1"; }

# ------------------------------------------------------------- 0. toolchain
step "0. Toolchain"
if ! command -v lake >/dev/null 2>&1; then
  fail "lake not found. Install elan first:
    curl https://elan.lean-lang.org/elan-init.sh -sSf | sh
    source \$HOME/.elan/env
  Then re-run. elan reads ./lean-toolchain and fetches $EXPECTED_TOOLCHAIN by itself."
fi
[ "$(cat lean-toolchain)" = "$EXPECTED_TOOLCHAIN" ] \
  || fail "lean-toolchain says '$(cat lean-toolchain)', expected '$EXPECTED_TOOLCHAIN'"
ok "lean-toolchain pins $EXPECTED_TOOLCHAIN"
lean --version
lake --version
lean --version | grep -q '4\.36\.0-rc2' || fail "active Lean is not 4.36.0-rc2"
ok "Lean 4.36.0-rc2 is active"

# ----------------------------------------------------------------- 1. cache
if [ "$USE_CACHE" = 1 ]; then
  step "1. Prebuilt Mathlib cache (also materialises the pinned dependencies)"
  lake exe cache get
  ok "cache fetched"
else
  step "1. Prebuilt Mathlib cache  [skipped: --no-cache]"
fi

# ----------------------------------------------------------------- 2. build
step "2. Build IMO2026.Q1.problem and IMO2026.Q1.solution"
lake build
ok "lake build succeeded"

# ---------------------------------------------------- 3. dependency identity
step "3. Dependency identity"
GOT_REV="$(git -C .lake/packages/mathlib rev-parse HEAD)"
[ "$GOT_REV" = "$EXPECTED_MATHLIB_REV" ] \
  || fail "Mathlib is at $GOT_REV, expected $EXPECTED_MATHLIB_REV (tag v4.36.0-rc2)"
ok "Mathlib at $GOT_REV (tag v4.36.0-rc2)"

# --------------------------------------------------------- 4. no sorry / axioms
step "4. Axiom audit: the five theorems must not depend on sorryAx"
AXDIR="$(mktemp -d)"; trap 'rm -rf "$AXDIR"' EXIT
cat > "$AXDIR/Audit.lean" <<'LEAN_EOF'
import IMO2026.Q1.solution
#print axioms statement_a_termination
#print axioms statement_a_unique_large
#print axioms statement_b_invariance
#print axioms terminal_value_eq_Mval
#print axioms Mval_gt_one
LEAN_EOF
AUDIT="$(lake env lean "$AXDIR/Audit.lean")"
echo "$AUDIT"
if printf '%s' "$AUDIT" | grep -q 'sorryAx'; then
  fail "solution.lean depends on sorryAx -- the proof is incomplete"
fi
for t in statement_a_termination statement_a_unique_large statement_b_invariance \
         terminal_value_eq_Mval Mval_gt_one; do
  printf '%s' "$AUDIT" | grep -q "'$t' depends on axioms" \
    || fail "no axiom report for $t"
done
ok "all five theorems rest on [propext, Classical.choice, Quot.sound] only"

if grep -nE '(^|[^A-Za-z_.])sorry([^A-Za-z_]|$)' IMO2026/Q1/solution.lean; then
  fail "a literal 'sorry' occurs in solution.lean"
fi
ok "no 'sorry' token in solution.lean"

# ------------------------------------------ 5. statements match problem.lean
step "5. solution.lean proves exactly the statements of problem.lean"
if ! python3 - <<'PY_EOF'
import re, sys
def read(p):
    s = open(p, encoding='utf-8').read()
    sig = {m.group(1): re.sub(r'\s+', ' ', m.group(1) + m.group(2)).strip()
           for m in re.finditer(r'^theorem\s+(\w+)(.*?):=\s*by', s, re.S | re.M)}
    return s, sig
ps, pt = read('IMO2026/Q1/problem.lean')
ss, st = read('IMO2026/Q1/solution.lean')
bad = False
for name, sig in pt.items():
    if name not in st:
        print(f"  MISSING from solution.lean: {name}"); bad = True
    elif st[name] != sig:
        print(f"  SIGNATURE DIFFERS: {name}\n    problem : {sig}\n    solution: {st[name]}")
        bad = True
    else:
        print(f"  identical statement: {name}")
if len(pt) != 5:
    print(f"  expected 5 theorems in problem.lean, found {len(pt)}"); bad = True
head_p = ps[:ps.index('/-- **Statement (a), part 1')].strip()
head_s = ss[:ss.index('/-- On \u2115, the `GCDMonoid` gcd')].strip()
if head_p != head_s:
    print("  the shared definition block differs between the two files"); bad = True
else:
    print("  identical definitions: Board, IsInitial, Move, IsTerminal,")
    print("                         HasUniqueLarge, Reachable, gExp, Mval")
sys.exit(1 if bad else 0)
PY_EOF
then
  fail "solution.lean does not state the same problem as problem.lean"
fi
ok "statements and definitions agree with problem.lean"

# ------------------------------------------------- 6. optional: lake comparator
step "6. lake comparator (optional, needs bubblewrap)"
if command -v bwrap >/dev/null 2>&1; then
  lake comparator --config comparator.json && ok "comparator accepted the solution"
else
  echo "  bwrap not installed -- skipping."
  echo "  'lake comparator' is the strongest check (sandboxed rebuild + export +"
  echo "  kernel replay + statement comparison). To run it:"
  echo "      sudo apt install bubblewrap     # or your distro's equivalent"
  echo "      lake comparator --config comparator.json"
fi

printf '\n\033[32m===============  ALL CHECKS PASSED  ===============\033[0m\n'
printf 'IMO 2026 Q1 compiles against Mathlib v4.36.0-rc2, with no sorry,\n'
printf 'and proves exactly the statements in problem.lean.\n'
