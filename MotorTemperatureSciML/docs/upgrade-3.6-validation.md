# MotorTemperatureSciML: Dyad 3.6 upgrade validation

Validated 2026-12-16.

- **Target:** Dyad 3.6.0 CLI, `dyad-3.6.0` Julia distribution (Julia 1.13.4).
- **Baseline:** this project on the repository's 3.5 `main` branch, run with
  `dyad-3.5.0` (Julia 1.13.2) and its committed 3.5 `generated/` tree.
- Runs used two Julia threads (`JULIA_NUM_THREADS=2`).

Key library versions resolved on 3.6 (3.5 baseline in brackets):
DataInterpolations 10.1.4 [9.5.0], LazyArrays 2.14.13 [2.14.4],
ArrayLayouts 1.16.1 [1.14], ModelingToolkit 11.46.1 [11.45.3],
DyadModelOptimizer 15.5.2 [15.5.1], DyadInterface 7.6.0, BlockComponents 5.1.0,
SciMLBase 3.58.0, OptimizationBase 5.10.1, Lux 1.33.0, LuxLib 1.16.0 [1.15.15],
NNlib 0.9.60 [0.9.45], ModelingToolkitNeuralNets 2.8.1, DyadData 2.3.0,
Parquet2 0.2.37.

## Source changes

- `generated/` was regenerated with the Dyad 3.6.0 CLI. No `.dyad` source
  changes were needed for the upgrade itself.
- `dyad/Models/Tests/TestTNNModel.dyad`: `TestTNNModelAnalysis` now sets
  `alg = ODEAlg.Auto()`, the 3.5 default, because it is more accurate and faster
  there (see [Solver choice](#solver-choice)).
- `Project.toml`: the LazyArrays bound was lifted from `2.13.1 - 2.14.4` to
  `2.13.1 - 2`. The cap existed because LazyArrays 2.14.5+ needs ArrayLayouts 1.15
  and Dyad 3.5 bundled 1.14. Dyad 3.6 bundles ArrayLayouts 1.16.1, so LazyArrays
  2.14.13 now resolves. With it, Parquet2 and the package precompile, and all tests
  and analyses below pass. The comment above the bound was updated.
- DataInterpolations 9 → 10: according to the
  [v10.0.0 release notes](https://github.com/SciML/DataInterpolations.jl/releases/tag/v10.0.0),
  v10 only relabels API that shipped in 9.2–9.5 (`Curvefit` moved to CurveFit.jl,
  and `BSplineInterpolation`/`BSplineApprox` were reparameterized). It adds a fix
  so that knot lookup with ForwardDiff `Dual` inputs searches on the primal value.
  `dyad/definitions.jl` (`FastVectorInterpolation`) uses only the
  Constant/SmoothedConstant/Linear/Quadratic/Lagrange/QuadraticSpline/CubicSpline/Akima
  constructors with `extrapolation` and `cache_parameters`, and
  `ExtrapolationType`. None of these changed. Compat `"8, 9, 10"` already allowed v10.
- README: the `julia +dyad-3.5.0` commands now use `dyad-3.6.0`, and the validation
  section links this report. Script headers had already been updated.

## Analysis inventory

All 11 concrete analyses were run. The two `partial analysis` declarations
(`TNNFreeRunAnalysis` and `TNNTrainingAnalysis`) are not runnable on their own and
were excluded. On 3.6 every analysis ran at its declared budget through
`scripts/validate_upgrade.jl`. On 3.5, A2 was not rerun (see below).

## Results

Solver return codes were `Success` for every analysis on both versions. For the
component and profile analyses, the "max sampled difference" column interpolates
the 3.6 solution linearly onto the 3.5 saved times. The temperature states are
normalized (°C / `MAX_TEMP`, `MAX_TEMP = 200`). The story analyses save on a fixed
0.5 s grid, so their time grids are identical on both versions.

| Analysis | 3.5 | 3.6 | Final-value change | Max sampled difference |
|---|---|---|---:|---:|
| Networks.Tests.TestConductanceNetAnalysis | Success | Success | 0 (100 signals) | 0 |
| Networks.Tests.TestPowerLossNetAnalysis | Success | Success | 4.1e-25 (78 signals) | 4.1e-25 |
| Models.Tests.TestTNNModelAnalysis (500 s) | Success, 15 saves | Success, 41 saves | 3.5e-6 (0.0007 °C) | 1.6e-5 (0.003 °C) |
| Models.Tests.TestTNNProfileAnalysis (2201 s) | Success, 318 saves | Success, 1282 saves | 4.3e-6 (0.0009 °C) | 3.2e-5 (0.006 °C) |
| Story.A1_UntrainedTNN | Success | Success | 3.5e-6 | 6.0e-5 (0.012 °C) |
| Story.A3_RetrainedTNN (same CSV on both) | Success | Success | 2.1e-5 | 1.2e-4 (0.024 °C) |
| Story.A4_CalibratedTNN | Success | Success | 2.9e-5 | 8.9e-5 (0.018 °C) |
| Story.A5_CalibratedTNNProfile60 | Success | Success | 4.1e-5 | 3.1e-4 (0.063 °C) |
| Story.A6_CalibratedTNNProfile62 | Success | Success | 1.1e-5 | 9.7e-5 (0.019 °C) |
| Story.A7_CalibratedTNNProfile74 | Success | Success | 8.6e-6 | 1.2e-4 (0.023 °C) |

Measured-temperature RMS error (°C). The channel order is permanent magnet, stator
yoke, stator tooth, stator winding:

| Analysis | 3.5 | 3.6 | Largest absolute RMS change |
|---|---|---|---:|
| Story.A1_UntrainedTNN | 38.54243 / 16.52352 / 29.83540 / 40.96570 | 38.54281 / 16.52395 / 29.83585 / 40.96617 | 0.00047 |
| Story.A3_RetrainedTNN | 3.07437 / 0.55254 / 0.49186 / 0.64968 | 3.07386 / 0.55297 / 0.49138 / 0.64882 | 0.00086 |
| Story.A4_CalibratedTNN | 0.58615 / 0.41274 / 0.35443 / 0.55280 | 0.58594 / 0.41327 / 0.35505 / 0.55346 | 0.00067 |
| Story.A5_CalibratedTNNProfile60 | 12.77348 / 15.29862 / 19.92812 / 26.23280 | 12.76921 / 15.29683 / 19.92618 / 26.23071 | 0.00427 |
| Story.A6_CalibratedTNNProfile62 | 7.30090 / 7.55872 / 9.83958 / 12.81488 | 7.30055 / 7.55898 / 9.83992 / 12.81558 | 0.00070 |
| Story.A7_CalibratedTNNProfile74 | 17.24750 / 14.62789 / 20.60899 / 27.38515 | 17.24792 / 14.62842 / 20.60933 / 27.38566 | 0.00051 |

The largest RMS change is 0.0043 °C (A5, permanent magnet). For comparison,
3.4 → 3.5 changed these by up to 0.0015 °C. The story free-runs use explicit
`Tsit5` on both versions with almost the same step counts (A4: 1169 accepted
steps on 3.5 and 1158 on 3.6), so the differences come from small numerical
differences in the right-hand side or step control. They are well below the
model's accuracy.

**Default-solver change in the two `TransientAnalysis` harnesses.** For
`TestTNNModelAnalysis` and `TestTNNProfileAnalysis`, the Dyad 3.6 compiler changed
the default `TransientAnalysis` `alg` from `ODEAlg.Auto()` to
`ODEAlg.AutoImplicit()`
([dyad-lang#2409](https://github.com/JuliaComputing/dyad-lang/pull/2409)).
`AutoImplicit()` resolves to `DefaultImplicitODEAlgorithm`, which starts on the
stiff branch. On 3.5 the solve runs `Tsit5` throughout (choice 1). On 3.6 it runs
`Rosenbrock23` (choice 3) from the first step, with the same `abstol`/`reltol`.
This explains the larger number of saved points (41 vs 15 and 1282 vs 318). The
final-state changes stay below 0.001 °C. The story analyses set their own solver
and are not affected. The numbers in the table above were measured with the 3.6
default. `TestTNNModelAnalysis` now declares `alg = ODEAlg.Auto()` (see
[Solver choice](#solver-choice)). Rerun with that setting, it saves 15 points like
3.5, and its final state differs from 3.5 by 3.2e-11 (6e-9 °C). The time grids differ
by up to 0.28 s. Linear interpolation onto the 3.5 times therefore gives a sampled
difference of up to 3.1e-6 (0.0006 °C), which mostly comes from interpolating
between the 15 coarse points rather than from the solution.
`TestTNNProfileAnalysis` keeps the 3.6 default.

### Solver choice

Each transient was solved at its declared tolerances (abstol = reltol = 1e-6,
saving every step) with `ODEAlg.Auto()` and with the 3.6 default
`ODEAlg.AutoImplicit()`. Each was compared with a Rodas5P reference at abstol =
reltol = 1e-10, interpolated to the solver's saved times. Vern9 at 1e-12 agrees
with the reference to 1.0e-13 (model) and 1.3e-7 (profile). Errors are the maximum
over the four normalized temperature states `cond_net.T` (×200 for °C). Times are
the best of 5 `run_analysis` calls on a prebuilt setup after a warm-up. All runs
returned `Success`.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| Models.Tests.TestTNNModelAnalysis | 9.5e-9 (2e-6 °C) | 4.7e-6 (0.0009 °C) | 0.2 ms | 0.6 ms | **Auto()**: about 490× more accurate and 3× faster (Tsit5 throughout, 14 steps vs 40 Rosenbrock23 steps) |
| Models.Tests.TestTNNProfileAnalysis | 4.2e-5 (0.008 °C) | 1.8e-5 (0.004 °C) | 1.6 ms | 11.2 ms | AutoImplicit (default): `Auto()` is 7× faster but 2.3× less accurate (final error 1.0e-5 vs 3.9e-7) |
| Networks.Tests.TestConductanceNetAnalysis | — | — | — | — | AutoImplicit (default): signal-only, no states |
| Networks.Tests.TestPowerLossNetAnalysis | — | — | — | — | AutoImplicit (default): signal-only, no states |

None of these transients writes committed data. The story analyses (A1–A7) use
their own solver settings and are unchanged.

### Training (A2) and reload (A3)

`Story.A2_TrainTNNQuick` was run on 3.6 at its **declared budget** (at most 30
augmented-Lagrangian outer iterations × 12 Adam epochs, 0.2 °C junction tolerance).
It returned **`Success`** after **10 outer iterations / 360 Adam updates**. The
optimizer took 1921 s (1960 s of analysis wall time, with two threads), and the
final objective was 0.0070633. Training RMS (measured, full profile) was 3.0739 /
0.5530 / 0.4914 / 0.6488 °C. The fitted parameters were written only to the
validation output directory, not to `assets/`.

This is not the six-update budget in the 3.5 doc. In the follow-up, A2's declared
budget was raised to the current 30 × 12 schedule (see
[followup-validation.md](followup-validation.md)). Sampling is stochastic and
unseeded, so a training run is not a deterministic regression metric. **A2 was not
rerun on 3.5**, because it would have added another roughly 30-minute run that
cannot be compared sample for sample. The recorded 3.5 run of the same declared
A2 (follow-up doc) returned `Success` after 9 outer / 324 updates, with training
RMS 3.3138 / 0.6028 / 0.5078 / 0.6553 °C. The 3.6 run is consistent with that.

For a deterministic cross-version check, **A3 loaded the same 3.6-trained CSV on
both versions**. The RMS errors in the table above differ by at most 0.00086 °C.
On 3.6, A3 reproduces A2's prediction exactly: the RMS vectors are identical.

## Tests

`Pkg.test()` on 3.6 passed **103/103** assertions, both before and after the
[solver choice](#solver-choice) change:

| Test set | Assertions |
|---|---:|
| Temperature normalization follows MAX_TEMP | 14 |
| Mux/demux preserve channel ordering | 43 |
| FastVectorInterpolation evaluates without allocating | 5 |
| Run outputs and reference inputs stay separate | 11 |
| Training schedule rejects ill-defined shooting problems | 14 |
| Shooting states start on the measured training trajectory | 6 |
| Adam callback refines physical shooting-state steps | 4 |
| TNN training-profile transient analysis | 6 |

The generated test sets are empty. The suite has grown since the 3.5 doc's 79
assertions; the follow-up work added the training-schedule, initialization and
learning-rate tests. The allocation-free interpolation test still passes with
DataInterpolations 10.

As on 3.5, loading Makie makes the runtime print an error for the optional
`MultibodyComponents.Render` extension ("Render does not have Makie in its
dependencies"). This demo does not use that extension, and the tests and
analyses are unaffected.

## 3.5 baseline environment note

The baseline has no committed manifest. A fresh `Pkg.instantiate()` on
`dyad-3.5.0` today resolves LuxLib 1.16.0, which calls
`NNlib.scaled_dot_product_attention_with_weights`. The 3.5 bundled NNlib 0.9.45
does not have that function, so Lux fails to precompile. This registry drift
affects only the 3.5 tree. The 3.5 numbers above therefore come from an untracked
copy of the baseline project (identical sources and committed 3.5 `generated/`)
with LuxLib constrained to 1.15 (`Pkg.add(name="LuxLib", version="1.15")` →
1.15.15). No tracked baseline file was changed.

## Reproduction

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2
cd MotorTemperatureSciML
julia +dyad-3.6.0 --project -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
DYAD_UPGRADE_OUTPUT=/path/to/v36 julia +dyad-3.6.0 --project scripts/validate_upgrade.jl

# 3.5 baseline (copy of the 3.5 `main` project, LuxLib constrained as above);
# A3 reads quick_params.csv copied from the 3.6 output directory.
cp /path/to/v36/quick_params.csv /path/to/v35/
DYAD_UPGRADE_OUTPUT=/path/to/v35 \
DYAD_UPGRADE_ONLY="Networks.Tests.TestConductanceNetAnalysis,Networks.Tests.TestPowerLossNetAnalysis,Models.Tests.TestTNNModelAnalysis,Models.Tests.TestTNNProfileAnalysis,Story.A1_UntrainedTNN,Story.A3_RetrainedTNN,Story.A4_CalibratedTNN,Story.A5_CalibratedTNNProfile60,Story.A6_CalibratedTNNProfile62,Story.A7_CalibratedTNNProfile74" \
  julia +dyad-3.5.0 --project=/path/to/baseline-copy /path/to/baseline-copy/scripts/validate_upgrade.jl
```

Each run writes `<analysis>.txt` (return codes, per-state final values, RMS
errors, optimizer stats) and `<analysis>-states.tsv` for every analysis. The
comparison read both directories, matched states by name, and took final-value
differences and the maximum absolute difference on the 3.5 saved times, with the
3.6 trajectory linearly interpolated when the grids differ. The solver choice was
read from `sol.alg_choice` of the returned solutions.

## Not run

- `Story.A2_TrainTNNQuick` on 3.5 (see above).
- The standalone `scripts/train_stochastic_ms.jl` (quick/short/full presets),
  `scripts/story.jl`, `scripts/validate_calibration.jl`,
  `scripts/animate_sms_training.jl`, `scripts/prepare_data.jl`, and the PyTorch
  reference trainer and its Python test.
- Plot and PNG artifact export.
- There is no `docs/Project.toml` or `scripts/Project.toml` environment to
  instantiate (`scripts/requirements.txt` is Python).
- The shipped calibration and data files were not changed.
