# DrivelineSciML: Dyad 3.6 upgrade validation

Validated on 2026-12-16.

- **Target:** Dyad CLI `3.6.0 (97a3db867)`, Julia distribution `dyad-3.6.0` (Julia 1.13.4).
  Resolved: BlockComponents 5.1.0, RotationalComponents 3.0.0, DyadInterface 7.6.0,
  DyadModelOptimizer 15.5.2, DyadData 2.3.0, ModelingToolkit 11.46.1,
  OrdinaryDiffEqDefault 2.6.2, DyadEcosystemDependencies 1.1.0.
- **Baseline:** the 3.5 `main` branch with its committed `generated/` code, run on
  `dyad-3.5.0` (Julia 1.13.2): BlockComponents 5.0.0, DyadInterface 7.5.1,
  DyadModelOptimizer 15.5.1, ModelingToolkit 11.45.3.
- Both runs used two Julia threads. The same driver
  (`scripts/validate_upgrade.jl`) ran each tree's own analyses, in separate processes.

The earlier [3.5 validation](upgrade-3.5-validation.md) and its
[calibration follow-up](followup-validation.md) are kept as records.

## Source changes

- `dyad/calibration.dyad`: `calibration_alg` and `optimizer` now use the enum values
  `DyadModelOptimizer.CalibrationAlg.SingleShooting()` and
  `DyadModelOptimizer.OptimizerAlg.Auto()`. Dyad 3.6 requires enums here. The settings
  are the same as before. This was done before this validation, together with the kernel
  and compat bump and the regeneration of `generated/` with the 3.6.0 CLI.
- Julia code in `src/`, `test/` and `scripts/` was checked for string comparisons
  against these fields. There are none, so no Julia changes were needed for the enum switch.
- `scripts/fix_analysis_codegen.jl` was **removed**. It worked around the 3.5-RC2 compiler
  emitting `@parameters (data::DyadData.DyadTimeseries)`
  ([dyad-lang #1958](https://github.com/JuliaComputing/dyad-lang/issues/1958), now closed).
  The 3.6 generated analyses don't declare a symbolic `data` parameter, so the script did
  nothing. Both calibration analyses construct (test suite) and run to completion
  (below) without it. The README's recompile instructions no longer mention it. The
  historical 3.5 and follow-up docs still describe it.
- `README.md`: commands now use `julia +dyad-3.6.0`, and the validation section links to
  this report.

- `dyad/harnesses.dyad`: `TestDrivelineChirpMaxwellOnlyTransient` and
  `TestDrivelineSlowCycleTransient` now set `alg = ODEAlg.Auto()`, the 3.5
  default, because it is more accurate or faster there (see
  [Solver choice](#solver-choice)). The other transients keep the 3.6 default.

No model equations, parameters, data, bounds, tolerances, step limits, horizons or
optimizer budgets were changed.

## Tests

`Pkg.instantiate()` followed by `Pkg.test()` on `dyad-3.6.0` **passed 27/27 assertions**
(215 s including precompilation). The suite was rerun after the
[solver choice](#solver-choice) change and passed 27/27 again:

| Testset | Pass |
|---|---:|
| Workflows reject failed results before chaining or export | 8 |
| Generated `DrivelineSciML` tests (no assertions) | 0 |
| Demo smoke tests | 13 |
| Calibration analyses construct through the Dyad pipeline | 2 |
| Two-stage calibration converges with resolved dynamics | 4 |

## Analysis inventory

Seven concrete analyses, all run at their declared horizons, tolerances and full
optimizer budgets (400 / 300 iterations). No reduced budgets were used.

| Analysis | Kind | 3.5 | 3.6 |
|---|---|---|---|
| TestTipInTorqueTransient | transient, 2 s | Success | Success |
| TestDrivelineChirpTransient | transient, 5 s | Success | Success |
| TestDrivelineChirpMaxwellOnlyTransient | transient, 5 s | Success | Success |
| TestDrivelineSlowCycleTransient | transient, 5 s | Success | Success |
| TestDrivelineTipInTransient | transient, 2 s | Success | Success |
| DrivelineStage1CalibrationAnalysis | calibration | Success (25 iters) | Success (28 iters) |
| DrivelineStage2CalibrationAnalysis | calibration (standalone, nominal Maxwell branch) | Success (7 iters) | Success (8 iters) |

## Transient comparison

States are matched by symbolic name on each analysis's own saved grid. The grids are
identical in both versions. The table shows engine angular speed `model.J_eng.w`
(rad/s), the observable the 3.5 report used. For the signal-only `TestTipInTorqueTransient`
it shows the torque output `source.y` (N·m).

| Analysis | Samples | 3.5 final | 3.6 final | Final change | Max sampled abs. difference | RMS difference |
|---|---:|---:|---:|---:|---:|---:|
| TestDrivelineChirpMaxwellOnlyTransient | 5001 | 147.271074446 | 147.271930434 | +8.56e-4 | 0.01114 | 4.92e-4 |
| TestDrivelineChirpTransient | 5001 | 147.271228992 | 147.271308430 | +7.94e-5 | 0.001038 | 1.30e-4 |
| TestDrivelineSlowCycleTransient | 1001 | -60.7338255575 | -60.7338213609 | +4.20e-6 | 8.30e-5 | 2.54e-5 |
| TestDrivelineTipInTransient | 4001 | 538.987924489 | 538.988762871 | +8.38e-4 | 0.002685 | 8.76e-4 |
| TestTipInTorqueTransient (N·m) | 4001 | 150.0 | 150.0 | 0 | 2.84e-14 | 8.38e-15 |

Over **all** states, `J_eng.w` has the largest difference in every dynamic harness
except slow cycle, where the accumulated angles `J_load.phi`/`J_eng.phi` differ by
9.13e-5 rad. The largest change, 0.0111 rad/s on the high-frequency Maxwell-only
chirp, is about 0.008% of the 147 rad/s speed scale. The 3.4 → 3.5 change on that
analysis was 0.0142 rad/s.

The table above was measured with the Dyad 3.6 default solver
(`ODEAlg.AutoImplicit()`) on every harness. Two harnesses now declare
`alg = ODEAlg.Auto()` (see [Solver choice](#solver-choice)). Rerun with that setting
against the same saved 3.5 outputs, their `J_eng.w` changes shrink:

| Analysis (now `Auto()`) | 3.6 final | Final change | Max sampled abs. difference | RMS difference |
|---|---:|---:|---:|---:|
| TestDrivelineChirpMaxwellOnlyTransient | 147.271079831 | +5.38e-6 | 3.48e-4 | 9.44e-5 |
| TestDrivelineSlowCycleTransient | -60.7338254737 | +8.39e-8 | 2.24e-6 | 2.68e-7 |

`J_eng.w` is still the largest change over all states for both. The other three
harnesses keep the 3.6 default, so their rows above still apply.

## Solver choice

The 3.6 compiler changed the default `TransientAnalysis` solver from `ODEAlg.Auto()`
to `ODEAlg.AutoImplicit()`. Each plain transient was solved at its declared
tolerances (abstol = reltol = 1e-6, declared `saveat`) with both settings and
compared with a reference: Rodas5P at abstol = reltol = 1e-10, cross-checked against
Vern9 at 1e-12 (`J_eng.w` agreement ≤ 1.5e-7 rad/s in every harness). Errors are
the maximum `J_eng.w` error (rad/s) over the saved grid. Times are the best of 10
`run_analysis` calls on a prebuilt setup after a warm-up, on a shared machine,
so treat ratios as ±10%. Every run returned `Success`. On these models `Auto()`
detects stiffness and runs mostly on its Rosenbrock branch, but with fewer steps.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| TestDrivelineChirpTransient | 4.38e-4 | 1.04e-3 | 0.039 s | 0.052 s | AutoImplicit (default): 2.4× more accurate on `J_eng.w`, but 1.3× faster only, and 2.2× less accurate over all states scaled |
| TestDrivelineChirpMaxwellOnlyTransient | 3.87e-4 | 1.14e-2 | 0.044 s | 0.050 s | **Auto()**: 29× more accurate, same cost |
| TestDrivelineSlowCycleTransient | 7.39e-5 | 1.07e-4 | 0.031 s | 0.050 s | **Auto()**: as accurate (1.45× smaller error), 1.55× faster |
| TestDrivelineTipInTransient | 2.11e-3 | 1.56e-3 | 0.031 s | 0.083 s | AutoImplicit (default): `Auto()` is 2.7× faster but its final error is 6.6× larger (1.7e-3 vs 2.6e-4) and its scaled all-state error 10× larger |
| TestTipInTorqueTransient | — | — | — | — | AutoImplicit (default): signal-only, no states, so no solver runs |

Accepted steps (Auto / AutoImplicit): chirp 20892 / 24047, Maxwell-only 21662 /
24134, slow cycle 15457 / 19448, tip-in 8915 / 21422. The comparison driver is
not part of the repository.

These transients don't produce the committed measurement CSVs.
`scripts/generate_calibration_data.jl` compiles the harness components itself and
solves them at 1e-9 with its own solver call, so this change does not affect
`assets/data/`. The calibration analyses set `alg = ODEAlg.Tsit5()` and are unchanged.

## Calibration results

Standalone analyses at their declared defaults. Stage 2 therefore uses the nominal
Maxwell branch, not the chained Stage 1 fit:

| Analysis | 3.5 parameters | 3.6 parameters | Objective 3.5 → 3.6 |
|---|---|---|---|
| DrivelineStage1CalibrationAnalysis (k1, c1, alpha) | `[293.832258211089, 1.0231046850551333, 46.77716680864454]` | `[293.83228967279666, 1.0231046343675105, 46.77717388375353]` | 0.09600304978259505 → 0.0960030500415091 |
| DrivelineStage2CalibrationAnalysis (alpha, beta_bw, gamma_bw) | `[41.24736923561341, 3.391481378638523, 0.05129945023324643]` | `[41.26540088023615, 3.392929961287328, 0.05130085318930466]` | 0.39605192073021844 → 0.39605153830293616 |

The maximum parameter changes are 3.15e-5 for Stage 1 (k1, about 1e-7 relative) and
0.0180 for Stage 2 (alpha, about 0.044%). The objectives change by +2.6e-10 and
-3.8e-7. **Stage 1 returns `Success` on 3.6**: raw MadNLP `SOLVE_SUCCEEDED`, 28
iterations, primal residual 0, dual residual 9.67e-7, below the 1e-4 tolerance. It
also returns `Success` on the 3.5.0 baseline (`SOLVE_SUCCEEDED`, 25 iterations, dual
residual 3.95e-7). The `Infeasible` Stage 1 result in the 3.5 report predates the
0.1 ms `dtmax` fix in the [follow-up](followup-validation.md). The fix is still in
`dyad/calibration.dyad`, and the unrestricted configuration was not rerun.
As before, standalone Stage 2 puts gamma near its 0.05 lower bound. This is optimizer
success only, not parameter recovery.

### Chained calibration and held-out validation

`scripts/run_calibration.jl` followed by `scripts/validate.jl`, then
`scripts/diagnose_calibration.jl`, in fresh processes on each version:

| Chained Stage 2 | Status (raw) | alpha | beta_bw | gamma_bw | Objective | Dual residual |
|---|---|---:|---:|---:|---:|---:|
| 3.5.0 baseline | **Infeasible** (`SEARCH_DIRECTION_BECOMES_TOO_SMALL`, 21 iters) | 49.628 | 4.9701 | 0.44369 | 0.012996100858 | 1.155e-4 |
| 3.6.0 | Success (`SOLVE_SUCCEEDED`, 16 iters) | 49.62657013890879 | 4.969879256688394 | 0.44361838099959017 | 0.012996167141 | 1.19e-5 |

On the current **3.5.0** distribution, the chained Stage 2 fit ended just above the
1e-4 dual tolerance. The workflow guard therefore refused to chain or export it
(`run_calibration.jl` exits with "Stage 2 calibration failed (Infeasible)"), so
`validate.jl` was not reached on 3.5. The 3.5 follow-up recorded `Success` (dual
residual 6.6e-5) on the 3.5.0-rc2 runtime. That earlier result was not reproduced on the
3.5.0 release in this run. On 3.6 the chained workflow succeeds and recovers almost the
same values as the follow-up's 1 ms row (alpha 49.6274, beta 4.96997, gamma 0.44367).

3.6 recovered vs truth: k1 293.83 (−2.06%), c1 1.0231 (+2.31%), Stage 1 alpha 46.78
(−6.45%). The chained Stage 2 gives alpha 49.63 (−0.75%), beta 4.970 (−0.60%) and gamma 0.4436
(−11.28%). The maximum hysteresis torque is 9.99 N·m against 10.00 N·m truth.

Held-out tip-in on 3.6 (`validate.jl`, all three simulations to 2 s; the ignored
`assets/validation_tipin.png` was written):

| Observable | Linear RMSE | Calibrated RMSE (3.6) | Reduction | Calibrated RMSE (3.5 report) |
|---|---:|---:|---:|---:|
| Engine speed (rad/s) | 0.5234271219 | 0.004488445076 | 99.142489% | 0.004489382271 |
| Speed difference (rad/s) | 0.6542660154 | 0.005610399507 | 99.142490% | 0.005611571803 |
| Isolator twist (rad) | 0.01072792596 | 9.126020208e-05 | 99.149321% | 9.128519010e-05 |

## Docs and scripts environments

This project has no `docs/Project.toml` or `scripts/Project.toml`. The scripts run in
the package environment.

## Reproduction

From `DrivelineSciML/`, with the JuliaHub juliaup variables set
(`JULIAUP_SERVER=https://juliahub.com/juliabin`,
`JULIAUP_DEPOT_PATH=$HOME/.julia/juliaup-depots/juliahub.com`) and `JULIA_NUM_THREADS=2`:

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
DYAD_UPGRADE_OUTPUT=/path/to/out36 julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl
GKSwstype=100 julia +dyad-3.6.0 --startup-file=no --project=. -e 'include("scripts/run_calibration.jl"); include("scripts/validate.jl")'
julia +dyad-3.6.0 --startup-file=no --project=. scripts/diagnose_calibration.jl
```

Baseline: the same `validate_upgrade.jl`, `run_calibration.jl`/`validate.jl` and
`diagnose_calibration.jl` commands with `julia +dyad-3.5.0`, run from the 3.5 `main`
checkout of `DrivelineSciML/` (committed `generated/`, not recompiled). The per-state
`*-states.tsv` files written by `validate_upgrade.jl` were compared by symbolic state name.

## Not run

Documentation was not built. The measurement CSVs were not regenerated
(`scripts/generate_calibration_data.jl` was not run). The unrestricted-step
(`dtmax = 0`) Stage 1 configuration from the 3.5 report was not rerun.
