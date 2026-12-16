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
dyad-lang#2409). None of the seven analyses set `alg` before the upgrade. After the
solver measurement below, `TestSatelliteClosedLoopSim` (`dyad/attitude_controller.dyad`)
now declares `alg = ODEAlg.Auto()`; the other six use the new default. Tolerances and stop
times are unchanged. The generated analyses also gain the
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
| `TestSatelliteClosedLoopSim` (now `Auto()`) | pass | pass | 33 | 0.261821931 | 5.547169e-14 (`sat₊tau_y`) | 4.201115e-14 |
| `TestSatelliteOpenLoopSim` | pass | pass | 15 | 0.5 | 6.383782e-15 (`sat₊phi_out`) | 6.383782e-15 |
| `TestSingleJetSim` | pass | pass | 11 | 0.5 | 0 | 0 |

Every run returned a successful retcode with finite samples; sample grids are identical
between versions. The `TestSatelliteClosedLoopSim` row was rerun on 3.6 after it was
switched to `alg = ODEAlg.Auto()` and compared with the saved 3.5 output. On the 3.6
default (`AutoImplicit()`) it had differed by up to 7.50e-05 (`sat₊tau_x`; endpoint
7.87e-06). The other six rows were measured with the 3.6 default. Magnitudes are in
each signal's native units and are diagnostic maxima, not a combined norm.

The largest changes are in commanded torques and jet commands, which have sharp
corners where the trapezoidal slew profiles switch phase; they are consistent with the
solver default change rather than a model change. The attitude and orbit states move
much less:

- `TestFullGNC6DOFSim`: Euler angles ≤ 9.6e-05 rad, body rates ≤ 9.5e-05 rad/s,
  ECI position ≤ 1.7e-03 m (`pos_y`, on a 6.76e6 m orbit). The jet-command change
  (0.0145 of a unit command) is a sampled transient; endpoint commands differ by 5e-08.
- `TestFullGNCSim`: Euler angles ≤ 5.9e-05 rad, body rates ≤ 6.4e-05 rad/s.
- `TestSatelliteClosedLoopSim`: on `Auto()` it reproduces 3.5 to 6e-14. On the 3.6
  default it differed by ≤ 1.2e-05 rad in Euler angles and ≤ 6.5e-06 rad/s in body rates.
- `TestOrbitPropagationSim`: largest scaled change 4.7e-12.

## Solver choice

Each analysis that does not set `alg` was measured on 3.6 with `ODEAlg.Auto()` and with
the 3.6 default `ODEAlg.AutoImplicit()` at its declared tolerances. The error is the
largest absolute difference from a tight reference over the 51-point grid and the signal
set used above. The reference is `Vern9` at abstol = reltol = 1e-12. It was cross-checked against
`Rodas5P` at 1e-10 and agreed within 1.4e-8 (FullGNC), 1.7e-7 (6-DOF jet commands),
5e-11 (ClosedLoop), 3e-13 (OpenLoop) and 1.4e-3 m on the 6.77e6 m orbit (2e-10
relative; OrbitPropagation). Times are the best of 3 solves after a warm-up, without
problem construction. A switch to `Auto()` needed a clearly smaller error (≥ ~3×) at
no more than ~1.5× the time, or similar error at ≥ ~1.5× less time.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| `TestSatelliteClosedLoopSim` | 1.34e-05 (`ctrl₊tau_x`) | 7.51e-05 (`ctrl₊tau_x`) | 0.40 ms (38 saves) | 0.52 ms (100 saves) | **`Auto()`**: 5.6× more accurate, 1.3× faster |
| `TestFullGNCSim` | 1.30e-03 (`sat₊tau_z`) | 6.47e-05 (`sat₊tau_x`) | 0.54 ms (111) | 2.7 ms (916) | default: Auto is 5× faster but 20× less accurate |
| `TestFullGNC6DOFSim` | 1.48e-02 (`jet2₊cmd`); 0.022 of scale | 1.32e-02 (`sat₊y_out`, m); 7.2e-04 of scale | 0.87 ms (128) | 5.0 ms (833) | default: Auto is 5.8× faster, but its jet commands are 30× less accurate relative to scale |
| `TestOrbitPropagationSim` | 1.37e-03 m | 1.38e-03 m | 2.3 ms (468) | 2.4 ms (474) | default: tie |
| `TestSatelliteOpenLoopSim` | 2.7e-13 | 2.7e-13 | 0.40 ms | 0.40 ms | default: tie |
| `TestAllocatorJetsSim` | 0 | 0 | 0.2 ms | 0.2 ms | default: no states (algebraic outputs only) |
| `TestSingleJetSim` | 0 | 0 | 0.2 ms | 0.2 ms | default: no states |

On `TestFullGNCSim` and `TestFullGNC6DOFSim`, `Auto()` switches to its stiff branch
during the run (`alg_choice` 1 and 3) and rejects about one step in three. Its
commanded torques and jet commands at the slew-profile corners are then much less
accurate than with `AutoImplicit()`, so those analyses stay on the default even though
`Auto()` is faster. The measurement script is
`scratchpad/sc_sat_mb_la_cl/solver_choice.jl` with config `sat.jl` (not committed).

## Tests

`Pkg.test(; allow_reresolve=false)` passes on 3.6. As on 3.5, the suite (generated
`tests.jl`) contains **zero assertions** (`Test Summary: SatelliteGNC | Total 0`).
The analysis runner above is the numerical check. After `TestSatelliteClosedLoopSim` was
switched to `Auto()`, `dyad compile .` was clean and `Pkg.test` still passes (0 assertions).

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
- Re-running 3.6 with `alg = ODEAlg.Auto()` against 3.5 for the six analyses that stay on
  the 3.6 default (their solver errors against a tight reference are in "Solver choice").
- No training or calibration analyses are defined in this project.
