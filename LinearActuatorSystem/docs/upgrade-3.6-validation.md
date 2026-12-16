# LinearActuatorSystem: Dyad 3.6 upgrade validation

Validated on 2026-12-16. This project had no Dyad 3.5 validation report. It joined
`main` already targeting Dyad 3.5 (`kernel = "3.5.0"`), so this report uses the
same layout as the other projects' 3.5 reports.

- **Target:** Dyad CLI `3.6.0 (97a3db867)`, Julia distribution `dyad-3.6.0` (Julia 1.13.4).
  Resolved: BlockComponents 5.1.0, ElectricalComponents 3.0.1, RotationalComponents 3.0.0,
  TranslationalComponents 3.0.1, ThermalComponents 3.0.0, DyadExampleComponents 2.0.0,
  DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1, OrdinaryDiffEqDefault 2.6.2.
- **Baseline:** the 3.5 `main` branch with its committed `generated/` code, run on
  `dyad-3.5.0` (Julia 1.13.2): BlockComponents 5.0.0, DyadInterface 7.5.1,
  ModelingToolkit 11.45.3.
- Two Julia threads, `--startup-file=no`. Each version ran in its own process.

## Source changes

- No `.dyad`, `src/` or `test/` changes were needed. Before this validation,
  `[dyad] kernel` was set to 3.6.0, compat was bumped to the dyad-3.6.0 distribution
  (BlockComponents 5.1.0, Electrical/Translational 3.0.1), the editor channel in
  `.vscode/settings.json` was set to dyad-3.6.0, and `generated/` was regenerated with the
  3.6.0 CLI.
- `scripts/analysis-notebook.ipynb`: the fallback `Pkg.add` of DyadOrchestrator now pins
  0.16.3, the version bundled with dyad-3.6.0. It was 0.12.0, which predates even the 3.5
  bundle (0.15.0). The fallback only runs when DyadOrchestrator can't be found in the
  distribution.
- `README.md`: a short "Dyad version" section links to this report.

## Analysis inventory

Seven concrete analyses. All are transient, with none partial and none training:

| Analysis | Model | Horizon | Tolerances |
|---|---|---:|---|
| `World` | `Hello` (template lumped thermal example in `dyad/hello.dyad`) | 10 s | defaults |
| `TestAveragedHBridgeTransient` | `TestAveragedHBridge` | 0.1 s | 1e-8 |
| `TestAveragedPWMTransient` | `TestAveragedPWM` | 0.02 s | 1e-9, `dtmax = 1e-5` |
| `TestHallSpeedSensorTransient` | `TestHallSpeedSensor` | 0.15 s | 1e-9 |
| `TestLeadScrewDriveTrainTransient` | `TestLeadScrewDriveTrain` | 2.0 s | 1e-9 |
| `TestSpeedProfileTransient` | `TestSpeedProfile` | 1.7 s | 1e-9, `dtmax = 1e-3` |
| `LinearActuatorTransient` | `LinearActuator` | 1.8 s | 1e-7 |

All seven returned `Success` and reached their full horizon on both versions, with
finite samples. `TestSpeedProfileTransient` has no states, so its signal is an observed
function of time.

## Results

Each analysis's dense solution was sampled at **201 equally spaced times** (both
endpoints included). Every state was compared, matched by symbolic name. The signals
checked by the snapshot tests, plus key `LinearActuator` observables, were also
compared. Differences are absolute, in each signal's units.

| Analysis / observable | 3.5 final | 3.6 final | Final change | Max sampled abs. difference |
|---|---:|---:|---:|---:|
| `TestAveragedHBridgeTransient` / `l_load.i` (A) | -11.7647058826 | -11.7647058824 | +2.57e-10 | 2.24e-6 |
| `TestAveragedHBridgeTransient` / `bridge.i_dc` (A) | 5.88235294131 | 5.88235294118 | -1.29e-10 | 1.12e-6 |
| `TestAveragedPWMTransient` / `pwm.m` | -0.0833333333 | -0.0833333333 | 0 | 1.80e-9 |
| `TestHallSpeedSensorTransient` / `hall.n` (rpm) | 95.4929680069 | 95.4929658487 | -2.16e-6 | 2.16e-6 |
| `TestLeadScrewDriveTrainTransient` / `carriage_mass.v` (m/s) | 0.157107545938 | 0.157107545939 | +8.9e-13 | 4.98e-9 |
| `TestSpeedProfileTransient` / `profile.n_ref` (rpm) | 0 | 0 | 0 | 0 |
| `LinearActuatorTransient` / `carriage_mass.v` (m/s) | 3.0e-18 | -1.1e-17 | -1.4e-17 | 3.59e-8 |
| `LinearActuatorTransient` / `carriage_mass.s` (m) | -3.35769923e-5 | -3.35769922e-5 | +1.0e-13 | 2.79e-10 |
| `LinearActuatorTransient` / `hall.n` (rpm) | 2.0e-13 | -1.1e-12 | -1.3e-12 | 9.84e-4 |
| `LinearActuatorTransient` / `current_sensor.i` (A) | 2.54647908947 | 2.54647908947 | +8.4e-15 | 1.47e-5 |
| `World` / `T` (K) | 299.999990711 | 299.999999991 | +9.28e-6 | 1.26e-3 |

Largest state differences per analysis:

- `LinearActuatorTransient`: `controller.speed_pi.integrator.x` 2.83e-3 (final 322.339,
  change -2.3e-13); `motor.inertia.w` 2.26e-4 rad/s. The speed loop runs at a 3000 rpm
  scale, so the 9.8e-4 rpm peak difference in `hall.n` is about 3e-7 relative.
- `TestHallSpeedSensorTransient`: `rotor.w` 2.26e-7 rad/s.
- `TestLeadScrewDriveTrainTransient`: `screw_inertia.w` 6.25e-6 rad/s.
- The other analyses are at or below 2.3e-6.

The template `World` analysis has default (loose) tolerances. Its 1.26 mK peak
difference comes from different adaptive steps (67 saved points on 3.6 against 36 on 3.5).
Every final value agrees with the analytic targets in `dyad/ComponentTests.dyad`
(−11.7647 A, 5.8824 A, −2/24, 95.4930 rpm, 0.157080 m/s, 0 rpm) on both versions. No
solver settings were changed.

## Tests

`Pkg.instantiate()` then `Pkg.test()` on `dyad-3.6.0`: **passed, 514/514 assertions** (122 s).
These are the generated snapshot/expectation tests: five component tests against
`test/snapshots/*.ref`, plus the `Hello` initial-value test. No snapshots were refreshed.
On the 3.5 baseline with `julia +dyad-3.5.0`, the same `Pkg.test()` also passes 514/514.

## Docs and scripts environments

There is no `docs/` or `scripts/Project.toml` environment. This `docs/` folder holds
only this report.

## Reproduction

From `LinearActuatorSystem/`, with `JULIAUP_SERVER=https://juliahub.com/juliabin`,
`JULIAUP_DEPOT_PATH=$HOME/.julia/juliaup-depots/juliahub.com` and `JULIA_NUM_THREADS=2`:

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
```

The comparison used a temporary driver, not committed. It calls each analysis function,
for example `LinearActuatorSystem.LinearActuatorTransient()`, then samples
`res.sol(range(t0, tend; length = 201); idxs = sym)` for every `unknowns` entry and the
signals listed above, and writes a TSV. It ran with `julia +dyad-3.6.0 --project=.` here
and with `julia +dyad-3.5.0 --project=.` in the 3.5 `main` checkout (committed
`generated/`, not recompiled). The two TSVs were compared column by column, by name.

## Not run

The analysis notebook was not run. No control-design work from `demo.md` exists yet
(trim, linearisation, auto-tuning, disk margins), so none was validated.
