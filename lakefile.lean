import Lake
open Lake DSL

package IMO2026 where
  leanOptions := #[
    ⟨`pp.unicode.fun, true⟩,
    ⟨`autoImplicit, false⟩
  ]

require mathlib from git
  "https://github.com/leanprover-community/mathlib4.git" @ "v4.36.0-rc2"

@[default_target]
lean_lib IMO2026 where
  globs := #[.submodules `IMO2026.Q1]
