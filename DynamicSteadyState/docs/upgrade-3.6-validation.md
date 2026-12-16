# Dyad 3.6 upgrade validation

Validated on 2026-12-16.

- **Target:** Dyad CLI `3.6.0 (97a3db867)`, Julia distribution `dyad-3.6.0` (Julia 1.13.4).
  Resolved in the shared root workspace manifest: BlockComponents 5.1.0,
  ThermalComponents 3.0.0, DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1,
  SteadyStateDiffEq 2.18.1.
- **Baseline:** the 3.5 `main` branch with its committed `generated/` code, run on
  `dyad-3.5.0` (Julia 1.13.2).
- Two Julia threads, `--startup-file=no`, default optimisation level.

The earlier [3.5 validation](upgrade-3.5-validation.md) is kept as a record.

## Source changes

- `dyad/building_model.dyad`, `OfficeOccupancy`: the Dyad 3.6.0 compiler emitted 14
  `misplace-comment` warnings ("this will be removed if this file is modified"). They
  were for the trailing `# to HH:MM, …` comments after each `ifelse(...)` line of the
  occupancy schedule. The same unchanged source compiled with the Dyad **3.5.0** CLI gives
  no such warnings, so this diagnostic is new in 3.6. The comments were moved into the
  comment block above the `occ =` equation, which lists the 14 segments in order. No code
  changed. After `dyad compile .` the warnings are gone and every generated file is
  byte-identical (`skipped … (byte identical)`).
- `README.md`: the Getting Started section now says Dyad 3.6 / Julia 1.13.4 /
  `dyad-3.6.0` and links to this report.
- `scripts/analysis-notebook.ipynb`: the fallback `Pkg.add` of DyadOrchestrator now
  pins 0.16.3, the version bundled with dyad-3.6.0 (was 0.15.0).
- `scripts/generate_diurnal_3d_gif.jl`: the usage comment now says `julia +dyad-3.6.0`
  instead of plain `julia`.

Before this validation, the kernel was pinned to 3.6.0, compat was bumped, the editor
channel was set to dyad-3.6.0, and `generated/` was regenerated with the 3.6.0 CLI. The
project is a root workspace member. `Pkg.resolve`/`Pkg.update` were not run and no
dependencies were changed. No model parameters, solver settings or initialisation
were changed.

## Analysis inventory

- `HVACSizing` (steady state)
- `ColdNightSizing` (steady state)
- `DiurnalOperation` (transient, 86400 s)

No training analyses are defined.

## Execution results

All three analyses returned `Success` on both versions, and `DiurnalOperation`
reached 86400 s. Unlike the 3.5 validation, these runs did **not** need
`--compiled-modules=no` (the workspace is precompiled). Observables are the same as in
the 3.5 report. Steady-state values are heating capacities: the negated heat flow of
each zone's setpoint source port. Transient zone temperatures were sampled every 300 s,
from 0 to 86400 s inclusive (289 samples).

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `HVACSizing` / zone 1 (W) | 4274.11411411 | 4274.11411411 | +0 | 0 |
| `HVACSizing` / zone 2 (W) | 1149.80514945 | 1149.80514945 | -2.27374e-13 | 2.27374e-13 |
| `HVACSizing` / zone 3 (W) | 5165.78078078 | 5165.78078078 | +0 | 0 |
| `ColdNightSizing` / zone 1 (W) | 7557.5975976 | 7557.5975976 | +0 | 0 |
| `ColdNightSizing` / zone 2 (W) | 1924.76767819 | 1924.76767819 | +2.27374e-13 | 2.27374e-13 |
| `ColdNightSizing` / zone 3 (W) | 7040.93093093 | 7040.93093093 | +0 | 0 |
| `DiurnalOperation` / zone 1 (K) | 292.731472903 | 292.731473677 | +7.73768e-07 | 0.000677969 |
| `DiurnalOperation` / zone 2 (K) | 293.733159222 | 293.733159325 | +1.03041e-07 | 0.00127799 |
| `DiurnalOperation` / zone 3 (K) | 292.823758039 | 292.823758467 | +4.27510e-07 | 0.00106000 |

The steady-state capacities agree to rounding. The diurnal temperatures differ by at
most 1.3 mK during the day and by under 1 µK at the end. The 3.4 → 3.5 differences were of
the same size (up to 3.6 mK). The 3.6 adaptive solve saved 896 points against 461 on
3.5. The analysis settings are unchanged, so this reflects different step choices in the
updated solver stack. The sampled comparison uses dense interpolation on the common
300 s grid.

## Tests

`Pkg.instantiate()` then `Pkg.test(; allow_reresolve=false)` on `dyad-3.6.0`:
**passed, 15/15 assertions** in "Building sizing and operation analyses" (111 s). The
generated component testset loads and has zero assertions.

## Docs environment

`docs/Project.toml` instantiates on `dyad-3.6.0` (Documenter 1.20.0, Plots
1.41.10+dyad.1, DynamicSteadyState via `[sources]`). It resolved its own ignored
`docs/Manifest.toml` and left the root workspace manifest alone. The docs were not built.

## Reproduction

From the repository root, with `JULIAUP_SERVER=https://juliahub.com/juliabin`,
`JULIAUP_DEPOT_PATH=$HOME/.julia/juliaup-depots/juliahub.com` and `JULIA_NUM_THREADS=2`:

```sh
(cd DynamicSteadyState && dyad compile .)
julia +dyad-3.6.0 --startup-file=no --project=DynamicSteadyState -e 'using Pkg; Pkg.instantiate(); Pkg.test(; allow_reresolve=false)'
julia +dyad-3.6.0 --startup-file=no --project=DynamicSteadyState/docs -e 'using Pkg; Pkg.instantiate()'
```

The numerical comparison used a temporary driver, not committed. It ran each analysis
and wrote the capacities and the 300 s zone-temperature grid to TSV, using
`julia +dyad-3.6.0 --project=DynamicSteadyState` and, from the 3.5 `main` checkout
(not recompiled), `julia +dyad-3.5.0 --project=DynamicSteadyState`. It reads the
values the same way as `test/analyses.jl`:
`-result.sol[model.zoneN_setpoint.port.Q_flow]` and `result.sol(t; idxs = model.building.zN.cap.T)`.

## Not run

Documentation rendering, the animated GIF export (`scripts/generate_diurnal_3d_gif.jl`)
and the interactive notebook were not run. No training workloads are defined.
