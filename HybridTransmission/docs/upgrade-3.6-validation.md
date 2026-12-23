# Dyad 3.6 upgrade validation — HybridTransmission

Validated on 2026-12-16.

- **Target:** Dyad CLI `3.6.0 (97a3db867)`, Julia distribution `dyad-3.6.0` (Julia 1.13.4).
  Resolved in the shared root workspace manifest: BlockComponents 5.1.0,
  RotationalComponents 3.0.0, DyadInterface 7.6.0, DyadData 2.3.0,
  ModelingToolkit 11.46.1, OrdinaryDiffEqDefault 2.6.2, Plots 1.41.10+dyad.1.
- **Baseline:** the 3.5 `main` branch with its committed `generated/` code, run on
  `dyad-3.5.0` (Julia 1.13.2).
- Two Julia threads. Default optimisation level, no `--compiled-modules=no`.

The earlier [3.5 validation](upgrade-3.5-validation.md) is kept as a record.

## Source changes

- No `.dyad`, `src/` or `test/` changes were needed. Before this validation, the kernel
  was pinned to 3.6.0, compat was bumped to the dyad-3.6.0 distribution, the editor
  channel was set to dyad-3.6.0, and `generated/` was regenerated with the 3.6.0 CLI.
- `README.md`: the "Requires Dyad 3.5" line now says 3.6 (Julia 1.13.4) and links to this report.
- `scripts/validate_upgrade.jl`: the header command now uses `julia +dyad-3.6.0`.
- `scripts/analysis-notebook.ipynb`: the fallback `Pkg.add` of DyadOrchestrator now
  pins 0.16.3, the version bundled with dyad-3.6.0 (was 0.15.0, the 3.5 bundle). The
  fallback only runs when DyadOrchestrator can't be found in the distribution.
- `scripts/solver_choice.jl` (new): the `Auto()` vs `AutoImplicit()` measurement in
  [Solver choice](#solver-choice).

This project is a member of the root workspace. `Pkg.resolve`/`Pkg.update` were not
run and no dependencies were changed.

## Tests

`Pkg.instantiate()` then `Pkg.test(; allow_reresolve=false)` on `dyad-3.6.0`:
**passed, 407/407 assertions** (113 s). The snapshots are unchanged.

## Analysis inventory and results

One concrete analysis, `TestPowerSplitHybrid` (765 s horizon, `reltol=1e-3`,
`abstol=1e-6`, `saveat=0.5`). It passed on both versions at its declared defaults:
successful return code, full horizon, finite states, 1531 saved points. No training
analyses are defined.

`scripts/validate_upgrade.jl` sampled the dense solution at the same **201 equally spaced
times** (both endpoints included) in each version. All 7 states were matched by symbolic
name:

| State | 3.5 final | 3.6 final | Final change | Max sampled abs. difference | RMS difference |
|---|---:|---:|---:|---:|---:|
| `battery.SOC` | 0.399176638308 | 0.399176638308 | +4.8e-15 | 7.5e-15 | 3.2e-15 |
| `battery.energy_discharged` | 391.605555300 | 391.605555300 | +2.3e-11 | 2.3e-11 | 1.2e-11 |
| `controller.engine_omega` | 288.039454950 | 288.039454950 | -5.7e-12 | 8.9e-12 | 3.8e-12 |
| `engine.fuel_consumed` | 1291.96931658 | 1291.96931658 | -8.2e-12 | 8.2e-12 | 3.6e-12 |
| `mg1.flange.phi` | 651302.602540 | 651302.602540 | -5.0e-9 | 5.0e-9 | 1.8e-9 |
| `mg2.flange.phi` | 51365.6402791 | 51365.6402791 | -1.7e-10 | 3.0e-10 | 1.9e-10 |
| `vehicle.omega_wheel` | 62.9500680716 | 62.9500680716 | +9.9e-13 | 5.8e-12 | 1.7e-12 |

The 3.5 → 3.6 change is at floating-point rounding level: the largest relative change is
about 1e-14. Fuel consumption ends at 1291.969317 g on both versions.

The 3.5.0 baseline values above come from the 3.5.0 release runtime. They differ from the
3.5 report's figures (for example, 1291.98468 g fuel), which were recorded on the
3.5.0-rc2 runtime. That rc2 → 3.5.0 difference is not a 3.6 change.

## Solver choice

The 3.6 compiler changed the default `TransientAnalysis` `alg` from `ODEAlg.Auto()` to
`ODEAlg.AutoImplicit()`. For this analysis the choice makes no difference, so it stays on
the 3.6 default. The model is a DAE with a mass matrix, so both `DefaultODEAlgorithm`
(`Auto`) and `DefaultImplicitODEAlgorithm` (`AutoImplicit`) go straight to `Rodas5P`. The
explicit solvers can't take a mass matrix. That is also why 3.5 and 3.6 agree to rounding.

The `ODEProblem` was built once with `DyadInterface.setup_analysis` at the declared
settings and solved as `run_analysis` does. The reference is `Rodas5P` at 1e-10, which
agrees with `FBDF` at 1e-10 to 6.7e-5 rad on `mg1.flange.phi` (9e-8 relative to its
6.5e5 rad scale). Errors are compared on all 1531 `saveat` points. Times are the best of
3 solves after warm-up.

| Analysis | `Auto` err | `AutoImplicit` err | `Auto` time | `AutoImplicit` time | Accepted steps | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `TestPowerSplitHybrid` | identical | identical | 0.69 ms | 0.73 ms | 83 / 83 | default: same solver (`Rodas5P`), bit-identical results |

Both return `Success`. For both, the error against the reference at the declared
`reltol = 1e-3` is up to 31.6 rad/s in `controller.engine_omega` during a transient
(3.1e-4 at the end), 0.086 g in `engine.fuel_consumed` (0.011 g at the end) and 2.8e-4 in
`battery.SOC`. That comes from the declared tolerance, not the solver default, and was
left unchanged.

## Docs and scripts environments

The project's `[workspace]` lists `scripts` and `docs`, but neither directory has a
`Project.toml`. There was no separate environment to instantiate. The project
instantiated without error.

## Reproduction

From `HybridTransmission/`, with `JULIAUP_SERVER=https://juliahub.com/juliabin`,
`JULIAUP_DEPOT_PATH=$HOME/.julia/juliaup-depots/juliahub.com` and `JULIA_NUM_THREADS=2`:

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(; allow_reresolve=false)'
julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl /path/to/out36
REF2=FBDF REFTOL2=1e-10 julia +dyad-3.6.0 --startup-file=no --project=. scripts/solver_choice.jl HybridTransmission 201 TestPowerSplitHybrid
```

Baseline: `julia +dyad-3.5.0 --startup-file=no --project=. scripts/validate_upgrade.jl /path/to/out35`
from the 3.5 `main` checkout of `HybridTransmission/` (not recompiled). The two
`TestPowerSplitHybrid.tsv` traces were compared column by column, by state name.

## Not run

The interactive notebook, documentation build and manual plotting were not run. No
snapshots were refreshed.
