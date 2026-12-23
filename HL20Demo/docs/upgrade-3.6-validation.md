# Dyad 3.6 upgrade validation

> **Note (after PR #51).** This record describes HL20Demo before PR #51: the aerodynamic core only, 20 test assertions and no declared analyses. The project now contains the fully graphical vehicle, atmosphere, controllers and mixer, and five declared analyses (`TestGravityOnlySim`, `AeroSweepTransient`, `TestHL20SubsonicSim`, `TestControllersSim`, `TestHL20FullSystemSim`). `generated/` was regenerated with the Dyad 3.6.0 CLI and `Pkg.test(; allow_reresolve=false)` passes 1569/1569 assertions on dyad-3.6.0. `TestControllersSim` declares `alg = ODEAlg.Auto()` (about 6× more accurate than the 3.6 default against a tight reference); the other four use the 3.6 default `AutoImplicit()`. No 3.5 → 3.6 trajectory comparison exists for the new analyses, because they did not exist on 3.5.

Validated on 2026-12-16 with the **Dyad 3.6.0 CLI** and the **dyad-3.6.0** Julia distribution (Julia 1.13.4). Two Julia threads. The baseline is the Dyad 3.5 `main` branch; the earlier [3.5 record](upgrade-3.5-validation.md) is kept unchanged.

Resolved libraries (project manifest, ignored): DyadInterface 7.6.0, DyadData 2.3.0, DyadEcosystemDependencies 1.1.0 (test target), ModelingToolkit 11.46.1, SciMLBase 3.58.0, Symbolics 7.49.0, Interpolations 0.16.3, EzXML 1.2.3, OrdinaryDiffEqDefault 2.6.2.

## Source changes

The coordinator bumped the kernel, compat entries (DyadInterface 7.6.0, DyadEcosystemDependencies 1.1.0, Julia 1.13.4) and editor channel, and regenerated `generated/` with the 3.6.0 CLI. No `.dyad`, `src/` or test change was needed. Handwritten changes:

- `scripts/analysis-notebook.ipynb`: the DyadOrchestrator fallback version is now 0.16.3, the version bundled with dyad-3.6.0 (was 0.15.0, the 3.5 bundle). The fallback only runs if the distribution copy is not found.
- `README.md`: the validation section now points to this record.

## Results

`Pkg.test(; allow_reresolve=false)` **passed: 20 assertions** (same as 3.5). They cover atmospheric tables, table-index aliases, invalid table names, finite polynomial values at four angles, and **construction of `HL20Demo.shared.HL20Aero`** (non-empty equations, correct name), so the aerodynamic core still constructs with the 3.6 ModelingToolkit/Symbolics stack. The generated test suites (`HL20Demo`, `HL20Demo.shared`) contain zero assertions, as in 3.5.

There are **zero declared analyses** (no `analysis` or `partial analysis` in `dyad/`). `test/validate_upgrade.jl` produced an empty inventory on 3.6, as on 3.5. The five full-flight analyses described in `assets/shared/hl20_spec.md` are instructions for a future agent-generated simulation; they are not implemented and were not run. No training is defined. There is therefore no numerical 3.5/3.6 trajectory comparison.

No `docs/Project.toml` or `scripts/Project.toml` exists.

## Reproduction

From the project directory, with `JULIA_NUM_THREADS=2`:

```sh
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results.toml
```

## Not run

The analysis notebook and the agent prompts in `scripts/` were not executed. The aerodynamic core was constructed but not structurally simplified or simulated (it has no closed test harness); the 3.5 baseline tests were not rerun for this record.
