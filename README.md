# DyadDemos

Dyad is a modeling and simulation platform. You describe a physical system — a
brake, a car suspension, a house losing heat — as a diagram of connected parts.
Dyad turns that diagram into equations it can simulate, tune, and fit to real
measurements.

This repository holds full-sized demos of that workflow. Each one is a
standalone project: open the folder, run it, and read its own README.

These demos use the **dyad-3.6.0** Julia distribution (Julia 1.13.4) and target the **3.6.0** Dyad CLI and **Dyad Studio 3.6.0**.

Install Dyad Studio 3.6.0 using the [Dyad installation instructions](https://help.juliahub.com/dyad/dev/installation.html).
Select the JuliaHub distribution with:

```sh
export JULIAUP_SERVER=https://juliahub.com/juliabin
juliaup add dyad-3.6.0
export JULIA_EXECUTABLE="julia +dyad-3.6.0"
```

Install the Dyad 3.6.0 CLI for your platform from the `v3.6.0` release of
`JuliaComputing/dyad-lang`, verify its release checksum and `dyad --version`,
and put `dyad` on PATH (or set `DYAD_CLI_PATH` for DyadHarness).
Private packages require JuliaHub credentials. In each demo directory, run
`julia +dyad-3.6.0 --project -e 'using Pkg; Pkg.instantiate()'` before compiling
with `dyad compile .`.

[The 3.5 validation notes](./UPGRADE_3_5.md) and per-demo reports preserve historical
toolchains and results; they are not validation of the 3.6.0 stack.

| | Demo | Description |
|---|---|---|
| <img src="./FrictionBrakeDemo/assets/icon.svg" width="48"/> | [**FrictionBrakeDemo**](./FrictionBrakeDemo/) | A vehicle friction brake system with thermal effects and a cycle test. |
| <img src="./TurkeyDemo/assets/icon.svg" width="48"/> | [**TurkeyDemo**](./TurkeyDemo/) | A discretized thermal model of a turkey cooking in an oven, with an interactive dashboard. |
| <img src="./CoffeeMugDemo/assets/icon.svg" width="48"/> | [**CoffeeMugDemo**](./CoffeeMugDemo/) | A modular thermal simulation of espresso cooling in a cup, with optional spoon and steam subsystems. |
| <img src="./HybridTransmission/assets/icon.svg" width="48"/> | [**HybridTransmission**](./HybridTransmission/) | A torque-split hybrid transmission model with ECMS control strategy over an EPA highway drive cycle. |
| <img src="./MakieWebinar/assets/icon.svg" width="48"/> | [**MakieWebinar**](./MakieWebinar/) | Demonstrations of using Makie interactive plotting with Dyad models, including dashboards and parameter sweeps. |
| <img src="./ThermalHouseDemo/assets/icon.svg" width="48"/> | [**ThermalHouseDemo**](./ThermalHouseDemo/) | A residential house thermal model covering envelope heat loss, infiltration, solar gains, and HVAC control. |
| <img src="./DynamicSteadyState/assets/icon.svg" width="48"/> | [**DynamicSteadyState**](./DynamicSteadyState/) | A three-zone office building thermal model with steady-state HVAC sizing and 24-hour diurnal transient operation. |
| <img src="./QuarterTruckSciML/assets/icon.svg" width="48"/> | [**QuarterTruckSciML**](./QuarterTruckSciML/) | A quarter-truck ride-comfort model showcasing two SciML workflows: training a neural network to recover suspension nonlinearities, and calibrating physical parameters from measurements. |
| <img src="./MotorTemperatureSciML/assets/icon.svg" width="48"/> | [**MotorTemperatureSciML**](./MotorTemperatureSciML/) | A Thermal Neural Network estimating four motor temperatures on the public Paderborn dataset: neural networks inside a lumped-parameter thermal ODE, trained with stochastic mini-batch multiple shooting and validated free-running against the PyTorch reference. |
| <img src="./DrivelineSciML/assets/icon.svg" width="48"/> | [**DrivelineSciML**](./DrivelineSciML/) | An electric car's driveline with a rubbery coupling nobody has measured: the demo works out how that coupling behaves from two shake tests, then checks the answer against a hard acceleration it never saw. |
| <img src="./PassiveSuspension/assets/icon.svg" width="48"/> | [**PassiveSuspension**](./PassiveSuspension/) | A quarter of a car driving over a rough road, where the shock absorbers are tuned until the ride is comfortable enough for the person in the seat. |
| <img src="./HL20Demo/assets/icon.svg" width="48"/> | [**HL20Demo**](./HL20Demo/) | An aerodynamic core and design brief for building an HL-20 spaceplane simulation with the Dyad Agent; full-flight analyses remain to be implemented. |
| <img src="./SatelliteGNC/assets/icon.svg" width="48"/> | [**SatelliteGNC**](./SatelliteGNC/) | A shoebox-sized satellite turning to point at a new target: it works out how fast it is already spinning, then fires eight small thrusters to swing around and hold still, both on its own and while orbiting. |
| <img src="./FIRFilterComponents/assets/icon.svg" width="48"/> | [**FIRFilterComponents**](./FIRFilterComponents/) | A clocked finite impulse response filter, showing sampled signals, delay history, and discrete filtering alongside continuous dynamics. |
| <img src="./CLibraryIntegration/assets/icon.svg" width="48"/> | [**CLibraryIntegration**](./CLibraryIntegration/) | Six small stages for bringing a C tire library into Julia and Dyad, including derivatives and stateful co-simulation. |
| <img src="./CFDReducedOrderModeling/assets/icon.svg" width="48"/> | [**CFDReducedOrderModeling**](./CFDReducedOrderModeling/) | Reduced-order thermal models learned from synthetic CFD snapshots, comparing SVD networks, neural ODE networks, and POD/DMDc. |
| <img src="./MultibodyDemo/assets/icon.svg" width="48"/> | [**MultibodyDemo**](./MultibodyDemo/) | Four planar multibody simulations: a pendulum, spring–damper, balancing robot, and car with tire slip. |
| <img src="./LinearActuatorSystem/assets/icon.svg" width="48"/> | [**LinearActuatorSystem**](./LinearActuatorSystem/) | A 24 V DC motor drives a lead screw that pushes a carriage back and forth, held at speed by a cascaded speed and current controller with Hall-sensor feedback. |
