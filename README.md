# IMO 2026 Q1 — Mathlib v4.36.0-rc2

Formal Lean 4 statement and solution for IMO 2026 Problem 1, from
<https://github.com/AxiomMath/IMO2026>, ported from Mathlib `v4.31.0` to
`v4.36.0-rc2`. Mathematical content unchanged.

    IMO2026/Q1/problem.lean    the five statements, bodies `sorry` (unchanged from upstream)
    IMO2026/Q1/solution.lean   the proofs (five API renames vs upstream)
    lean-toolchain             leanprover/lean4:v4.36.0-rc2
    lakefile.lean              requires mathlib @ v4.36.0-rc2
    lake-manifest.json         exact dependency revisions
    comparator.json            config for `lake comparator`
    check.sh                   build + verify
    PORTING.md                 every change, why, and how it was verified

## Build and check

    ./check.sh

Needs `elan` (`curl https://elan.lean-lang.org/elan-init.sh -sSf | sh`); the
toolchain itself is picked up from `lean-toolchain`. The first run downloads
the prebuilt Mathlib cache (a few GB) via `lake exe cache get`.

Or by hand:

    lake exe cache get
    lake build
