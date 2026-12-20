# IMO 2026 Q1 — ported from Mathlib `v4.31.0` to `v4.36.0-rc2`

Source: <https://github.com/AxiomMath/IMO2026> (AxiomProver, Axiom Math), Q1 only.

| | upstream | this package |
|---|---|---|
| `lean-toolchain` | `leanprover/lean4:v4.31.0` | `leanprover/lean4:v4.36.0-rc2` |
| Mathlib | `v4.31.0` (`fabf563a…`) | `v4.36.0-rc2` (`9d581dff…`) |

**No mathematical content was changed.** The definitions (`Board`, `IsInitial`,
`Move`, `IsTerminal`, `HasUniqueLarge`, `Reachable`, `gExp`, `Mval`), the five
theorem statements, and the structure of every proof are byte-identical to
upstream apart from the five API renames listed below.

`IMO2026/Q1/problem.lean` is **unchanged** — not one character. It compiles
as-is under `v4.36.0-rc2`.

---

## Changes to `IMO2026/Q1/solution.lean`

Five edits, all of them Mathlib/Lean API renames. Nothing else.

### 1. `Nat.factorization_prod_pow_eq_self` → `Nat.prod_factorization_pow_eq_self`

```diff
-  exact Nat.factorization_prod_pow_eq_self hM0
+  exact Nat.prod_factorization_pow_eq_self hM0
```

This is the only change that was a hard compile **error**, and the only one that
is dangerous, because the old name still exists and now means a *different
theorem*:

| name | `v4.31.0` | `v4.36.0-rc2` |
|---|---|---|
| `Nat.factorization_prod_pow_eq_self` | `(hn : n ≠ 0) : n.factorization.prod (·^·) = n` | `(hf : ∀ p ∈ f.support, Prime p) : (f.prod (·^·)).factorization = f` |
| `Nat.prod_factorization_pow_eq_self` | — | `(hn : n ≠ 0) : n.factorization.prod (·^·) = n` ← what we need |
| `Nat.prod_pow_factorization_eq_self` | `(hf : …) : (f.prod (·^·)).factorization = f` | deprecated alias (2026-09-19) |

So the statement we rely on was renamed to `prod_factorization_pow_eq_self`,
and its old name was reused for the converse direction. Upstream’s call now
fails with *“argument `hM0` has type `M ≠ 0` but is expected to have type
`∀ p ∈ Finsupp.support ?f, Nat.Prime p`”*.
Defined in `Mathlib/Data/Nat/Factorization/Defs.lean:97`.

### 2. `if_false` / `if_true` → `ite_false` / `ite_true`

```diff
-    simp only [hnotgcd, if_false, hbig, if_true]
+    simp only [hnotgcd, ite_false, hbig, ite_true]
```

Deprecated in Lean core. Same statements, new names.

### 3. `Finset.single_le_prod'` → `Finset.single_le_prod`

```diff
-    apply Finset.single_le_prod' (f := fun q => q ^ gExp q B₀)
+    apply Finset.single_le_prod (f := fun q => q ^ gExp q B₀)
```

Deprecated; identical signature
(`Mathlib/Algebra/Order/BigOperators/Group/Finset.lean:273`).

### 4. `push_neg` → `push Not`  (4 occurrences)

The `push_neg` tactic is deprecated in favour of the general `push` tactic.
`push Not` is exactly what `push_neg` now expands to.

### 5. `haveI :` → `have :`  (4 occurrences, all `Fact p.Prime` instances)

`linter.style.haveILetI`, on by default now, flags `haveI` when the goal is a
proposition. `have` still registers the local instance, so
`haveI : Fact p.Prime := ⟨hp⟩` → `have : Fact p.Prime := ⟨hp⟩` is behaviour-
preserving. Cosmetic: revert it if you prefer upstream’s text.

### Not changed

* `set_option backward.isDefEq.respectTransparency false` — still a valid
  option in Lean 4.36 (`Init/MetaTypes.lean`), kept as upstream has it.
* `open scoped ArithmeticFunction`, `ArithmeticFunction.cardFactors`,
  `cardFactors_apply`, `cardFactors_pos_iff_one_lt` — all still present.
  (The module `Mathlib.NumberTheory.ArithmeticFunction` is now the directory
  `Mathlib/NumberTheory/ArithmeticFunction/`, with `cardFactors` in
  `…/Misc.lean`, but since the file does `import Mathlib` this is invisible.)
* One pre-existing `linter.unusedVariables` warning survives: the binder `hp`
  in `exists_large_of_gExp` is never used. It is upstream’s, left alone.

### Note on Mathlib’s new module system

Mathlib `v4.36.0-rc2` has adopted Lean’s module system — its own files now open
with `module` and use `public import`. Plain (non-`module`) files such as these
two may still `import` such modules normally, so nothing in `problem.lean` or
`solution.lean` has to change for it.

---

## What was verified, and how

Both files were compiled with Lean `4.36.0-rc2` against Mathlib
`v4.36.0-rc2` (rev `9d581dfff2e41de989072ea63abf3daf69311520`):

* `solution.lean` — compiles with **no errors**; the only message is the
  pre-existing unused-binder warning above.
* `problem.lean` — compiles with exactly 5 `declaration uses 'sorry'`
  warnings, one per statement, and nothing else.
* `#print axioms` on each of the five theorems reports
  `[propext, Classical.choice, Quot.sound]` — **no `sorryAx`**, so the proofs
  are complete.
* The five theorem signatures and the whole shared definition block are
  byte-identical between `problem.lean` and `solution.lean`.

One caveat, worth knowing before you run it. The verification compile used an
explicit import list covering what the proof needs
(`Mathlib.Algebra.GCDMonoid.Nat`, `…NumberTheory.ArithmeticFunction.Misc`,
`…Padics.PadicVal.Basic`, `…Data.Nat.Factorization.Basic`, `…Logic.Relation`,
`…Tactic.Linarith`, `…Tactic.IntervalCases`, `…Tactic.Push`, `…Tactic.Ring`,
`…Algebra.Order.BigOperators.Group.Finset`, `…Algebra.GCDMonoid.Multiset`)
rather than the full `import Mathlib`, because the machine it ran on could not
reach Mathlib’s prebuilt-cache server and building all 8 667 Mathlib modules
from source was out of reach. The shipped files keep upstream’s `import
Mathlib`. A larger import set only ever *adds* `simp` lemmas, and the only
place in this proof where that could matter is:

```lean
  have hcountB : countLarge B = 2 + countLarge s := by
    rw [hB, countLarge_cons, countLarge_cons]
    simp [hm, hn]        -- ← bare simp, followed by another tactic
    omega
```

If the wider `simp` set of a full `import Mathlib` closes that goal outright,
`omega` would then report *“No goals to be solved”*. The drop-in fix, which is
precisely what `simp [hm, hn]` resolves to here (per `simp?`) and is immune to
the import set, is:

```lean
    simp only [hm, ↓reduceIte, hn]
```

Every other `simp` in the file is either `simp only` (fixed lemma list) or the
goal-closing tactic of its block, where extra lemmas cannot hurt.

---

## Running the check

```bash
unzip imo2026-q1-mathlib-v4.36.0-rc2.zip
cd imo2026-q1-mathlib-v4.36.0-rc2
./check.sh
```

`check.sh` verifies the toolchain, fetches the prebuilt Mathlib cache, builds
both modules, audits the axioms, and compares `solution.lean`’s statements
against `problem.lean`’s. With bubblewrap installed it also runs
`lake comparator --config comparator.json`, Lean’s own sandboxed judge
(rebuild + export + kernel replay + statement comparison) — the same tool
upstream used.
