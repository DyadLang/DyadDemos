# Dyad 3.6 upgrade validation

Validated 2026-12-16 with the Dyad 3.6.0 CLI and the `dyad-3.6.0` Julia distribution
(Julia 1.13.4). The baseline is the 3.5 `main` branch run on `dyad-3.5.0` (Julia 1.13.2)
with its committed 3.5-generated code. Package manifests were instantiated and remain
ignored.

Resolved key versions on 3.6: DyadInterface 7.6.0, DyadEcosystemDependencies 1.1.0,
ModelingToolkit 11.46.1, DyadData 2.3.0, OrdinaryDiffEqDefault 2.6.2,
Plots 1.41.10+dyad.1, GR 0.73.30. (3.5 baseline: DyadEcosystemDependencies 0.11.20,
DyadInterface 7.5.1.)

## Source changes

The upgrade commit set `[dyad] kernel = "3.6.0"`, the 3.6 compat bounds and editor
channel, and regenerated `generated/` with the 3.6.0 CLI. No `.dyad`, `src/` or `test/`
change was needed for the 3.6 compiler or runtime. The dynamics, controller, observer,
allocator and trajectory formulas are unchanged.
The notebook's DyadOrchestrator fallback pin (used only when the package cannot be
found, which does not happen on the distribution) moved from 0.15.0 to 0.16.3, the
version bundled with dyad-3.6.0. The notebook was not executed.

One generated-code change affects numerics: the 3.6 compiler defaults
`TransientAnalysis` to `alg = ODEAlg.AutoImplicit()` (3.5: `ODEAlg.Auto()`;
dyad-lang#2409). None of the seven analyses sets `alg`, so all of them now use the new
default. Tolerances and stop times are unchanged. The generated analyses also gain the
new `dt`, `maxiters` and `inline_linear_sccs` parameters at their defaults.

## Results

All seven declared analyses (no `partial analysis` is run) were executed with their
declared defaults on both versions by the existing runner `test/validate_upgrade.jl`
(3.5 copy in the baseline tree, 3.6 copy here; identical scripts). Each trajectory is
sampled at 51 evenly spaced times; the signal set is the same as in the 3.5 report
(states and declared outputs, plus observed variables for models with at most
20 variables). Old = 3.5 `main`, new = 3.6.

| Analysis | 3.5 | 3.6 | Signals | Largest final magnitude | Max sampled 3.5/3.6 change | Max endpoint change |
|---|---|---|---:|---:|---:|---:|
| `TestAllocatorJetsSim` | pass | pass | 110 | 0.2307692 | 2.168404e-19 (`jet8₊tz_out`) | 2.168404e-19 |
| `TestFullGNC6DOFSim` | pass | pass | 185 | 6764045.79 | 0.01453830 (`jet3₊cmd_clamped`) | 8.513971e-04 |
| `TestFullGNCSim` | pass | pass | 60 | 0.52361907 | 0.001487338 (`sat₊tau_x`) | 4.705316e-07 |
| `TestOrbitPropagationSim` | pass | pass | 30 | 6770999.91 | 2.312078e-05 (`sat₊x_out`, m) | 3.231173e-06 |
| `TestSatelliteClosedLoopSim` | pass | pass | 33 | 0.261822088 | 7.501364e-05 (`sat₊tau_x`) | 7.871433e-06 |
| `TestSatelliteOpenLoopSim` | pass | pass | 15 | 0.5 | 6.383782e-15 (`sat₊phi_out`) | 6.383782e-15 |
| `TestSingleJetSim` | pass | pass | 11 | 0.5 | 0 | 0 |

Every run returned a successful retcode with finite samples; sample grids are identical
between versions. Magnitudes are in each signal's native units and are diagnostic maxima,
not a combined norm.

The largest changes are in commanded torques and jet commands, which have sharp
corners where the trapezoidal slew profiles switch phase; they are consistent with the
solver default change rather than a model change. The attitude and orbit states move
much less:

- `TestFullGNC6DOFSim`: Euler angles ≤ 9.6e-05 rad, body rates ≤ 9.5e-05 rad/s,
  ECI position ≤ 1.7e-03 m (`pos_y`, on a 6.76e6 m orbit). The jet-command change
  (0.0145 of a unit command) is a sampled transient; endpoint commands differ by 5e-08.
- `TestFullGNCSim`: Euler angles ≤ 5.9e-05 rad, body rates ≤ 6.4e-05 rad/s.
- `TestSatelliteClosedLoopSim`: Euler angles ≤ 1.2e-05 rad, body rates ≤ 6.5e-06 rad/s.
- `TestOrbitPropagationSim`: largest scaled change 4.7e-12.

## Tests

`Pkg.test(; allow_reresolve=false)` passes on 3.6. As on 3.5, the suite (generated
`tests.jl`) contains **zero assertions** (`Test Summary: SatelliteGNC | Total 0`).
The analysis runner above is the numerical check.

The `docs/` environment instantiates on 3.6 (Documenter 1.20.0, Plots 1.41.10+dyad.1).
The documentation was not built.

## Reproduction

From `SatelliteGNC/` (with `JULIAUP_SERVER`/`JULIAUP_DEPOT_PATH` set for the JuliaHub
channels; `JULIA_NUM_THREADS=2`, `JULIA_NUM_PRECOMPILE_TASKS=2` were used):

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(; allow_reresolve=false)'
julia +dyad-3.6.0 --startup-file=no --project=. test/validate_upgrade.jl results-3.6.toml
julia +dyad-3.6.0 --startup-file=no --project=docs -e 'using Pkg; Pkg.instantiate()'
```

Baseline, from `SatelliteGNC/` in a checkout of the 3.5 `main` branch:

```sh
julia +dyad-3.5.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.5.0 --startup-file=no --project=. test/validate_upgrade.jl results-3.5.toml
```

The table was computed from the two TOML files: per common signal, the maximum absolute
difference over the 51 samples, and the absolute difference at the last sample.

## Not run

- Documentation build (generated docs pages, Documenter HTML) and the notebook.
- Re-running 3.6 with `alg = ODEAlg.Auto()` to isolate the solver-default change.
- No training or calibration analyses are defined in this project.
