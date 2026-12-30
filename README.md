# DyadDemos

Dyad is a modeling and simulation platform. You describe a physical system — a
brake, a car suspension, a house losing heat — as a diagram of connected parts.
Dyad turns that diagram into equations it can simulate, tune, and fit to real
measurements.

This repository collects full-sized demos of that workflow. Each demo is a
standalone project in its own repository under
[DyadLang](https://github.com/DyadLang); here they appear as git submodules,
grouped by vertical. Open a demo, run it, and read its own README.

These demos use the **dyad-3.6.0** Julia distribution (Julia 1.13.4) and target the **3.6.0** Dyad CLI.
See [the 3.6 upgrade and validation notes](./UPGRADE_3_6.md) for results ([3.5 notes](./UPGRADE_3_5.md) for toolchain setup).

## Getting the demos

To get **one demo**, clone its repository directly (the tables below link to each one):

```sh
git clone https://github.com/DyadLang/SedanDemo.git
```

To get **every demo**, clone this repository with its submodules:

```sh
git clone --recursive https://github.com/DyadLang/DyadDemos.git
# or, in an existing clone:
git submodule update --init
```

A plain `git clone` or GitHub's "Download ZIP" leaves the demo folders empty;
use one of the commands above. After pulling, run `git submodule update --init`
again to check out the demo versions this repository pins.

To change a demo, open a pull request in that demo's repository.

## Automotive

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/FrictionBrakeDemo/main/assets/icon.svg" width="48"/> | [**FrictionBrakeDemo**](https://github.com/DyadLang/FrictionBrakeDemo) | A vehicle friction brake system with thermal effects and a cycle test. |
| <img src="https://raw.githubusercontent.com/DyadLang/HybridTransmission/main/assets/icon.svg" width="48"/> | [**HybridTransmission**](https://github.com/DyadLang/HybridTransmission) | A torque-split hybrid transmission model with ECMS control strategy over an EPA highway drive cycle. |
| <img src="https://raw.githubusercontent.com/DyadLang/DrivelineSciML/main/assets/icon.svg" width="48"/> | [**DrivelineSciML**](https://github.com/DyadLang/DrivelineSciML) | An electric car's driveline with a rubbery coupling nobody has measured: the demo works out how that coupling behaves from two shake tests, then checks the answer against a hard acceleration it never saw. |
| <img src="https://raw.githubusercontent.com/DyadLang/QuarterTruckSciML/main/assets/icon.svg" width="48"/> | [**QuarterTruckSciML**](https://github.com/DyadLang/QuarterTruckSciML) | A quarter-truck ride-comfort model showcasing two SciML workflows: training a neural network to recover suspension nonlinearities, and calibrating physical parameters from measurements. |
| <img src="https://raw.githubusercontent.com/DyadLang/PassiveSuspension/main/assets/icon.svg" width="48"/> | [**PassiveSuspension**](https://github.com/DyadLang/PassiveSuspension) | A quarter of a car driving over a rough road, where the shock absorbers are tuned until the ride is comfortable enough for the person in the seat. |
| <img src="https://raw.githubusercontent.com/DyadLang/SedanDemo/main/assets/icon.svg" width="48"/> | [**SedanDemo**](https://github.com/DyadLang/SedanDemo) | A full-vehicle sedan with double-wishbone suspension, TMeasy tires, steering, CVT powertrain and brakes, built from 3D multibody components and validated against Project Chrono, with a reusable `VehicleComponents` library. |

## Aerospace

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/HL20Demo/main/assets/icon.svg" width="48"/> | [**HL20Demo**](https://github.com/DyadLang/HL20Demo) | A fully graphical 6-DOF HL-20 spaceplane simulation: block-diagram aerodynamics, rigid-body dynamics, atmosphere, SAS control laws, mixer, and closed-loop pitch-pulse validation. |
| <img src="https://raw.githubusercontent.com/DyadLang/SatelliteGNC/main/assets/icon.svg" width="48"/> | [**SatelliteGNC**](https://github.com/DyadLang/SatelliteGNC) | A small geostationary satellite that is released tumbling, stops its own spin and turns to face its target. Its flight software compiles to a C library, which you can watch flying the satellite in a live 3D view while you hit it with debris or break its thrusters. |
| <img src="https://raw.githubusercontent.com/DyadLang/RL10AGolden/master/assets/icons/engine.svg" width="48"/> | [**RL10AGolden**](https://github.com/DyadLang/RL10AGolden) | The RL10A-3-3A rocket engine rebuilt from NASA TM-107318 as a golden reference: every equation and parameter traces to the report, and the model meets its start-transient and steady-state accuracy criteria. |
| <img src="https://raw.githubusercontent.com/DyadLang/F16FlightControls/master/assets/f16_plant_model.svg" width="48"/> | [**F16FlightControls**](https://github.com/DyadLang/F16FlightControls) | An eight-step workshop that takes a 6-degree-of-freedom F-16 from trim to working controllers: linearization, continuous and 100 Hz digital LQG regulators, 3-D animation, C code generation, and gain-scheduled MPC across the flight envelope. |
| <img src="https://raw.githubusercontent.com/DyadLang/FlightControlActuatorDemo/main/assets/icon.svg" width="48"/> | [**FlightControlActuatorDemo**](https://github.com/DyadLang/FlightControlActuatorDemo) | An electric flight-control actuator from 270 V supply to control surface: when the supply sags to 200 V the ram rate falls from 100 to 82 mm/s under a 20 kN load, and field weakening or a rewound motor brings it back. Includes stability margins and generated C for the controller. |

## Buildings

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/ThermalHouseDemo/main/assets/icon.svg" width="48"/> | [**ThermalHouseDemo**](https://github.com/DyadLang/ThermalHouseDemo) | A residential house thermal model covering envelope heat loss, infiltration, solar gains, and HVAC control. |
| <img src="https://raw.githubusercontent.com/DyadLang/DynamicSteadyState/main/assets/icon.svg" width="48"/> | [**DynamicSteadyState**](https://github.com/DyadLang/DynamicSteadyState) | A three-zone office building thermal model with steady-state HVAC sizing and 24-hour diurnal transient operation. |

## Electrification

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/MotorTemperatureSciML/main/assets/icon.svg" width="48"/> | [**MotorTemperatureSciML**](https://github.com/DyadLang/MotorTemperatureSciML) | A Thermal Neural Network estimating four motor temperatures on the public Paderborn dataset: neural networks inside a lumped-parameter thermal ODE, trained with stochastic mini-batch multiple shooting and validated free-running against the PyTorch reference. |
| <img src="https://raw.githubusercontent.com/DyadLang/LinearActuatorSystem/main/assets/icon.svg" width="48"/> | [**LinearActuatorSystem**](https://github.com/DyadLang/LinearActuatorSystem) | A 24 V DC motor drives a lead screw that pushes a carriage back and forth, held at speed by a cascaded speed and current controller with Hall-sensor feedback. |

## Energy

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/GasTurbineEngineComponents/main/assets/icon.svg" width="48"/> | [**GasTurbineEngineComponents**](https://github.com/DyadLang/GasTurbineEngineComponents) | A power-plant gas turbine whose turbine section wears out during an hour of changing load, and an estimator that works out what went wrong, how badly and when from six noisy sensors. |

## Thermal and fluids

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/CFDReducedOrderModeling/main/assets/icon.svg" width="48"/> | [**CFDReducedOrderModeling**](https://github.com/DyadLang/CFDReducedOrderModeling) | Reduced-order thermal models learned from synthetic CFD snapshots, comparing SVD networks, neural ODE networks, and POD/DMDc. |
| <img src="https://raw.githubusercontent.com/DyadLang/TurkeyDemo/main/assets/icon.svg" width="48"/> | [**TurkeyDemo**](https://github.com/DyadLang/TurkeyDemo) | A discretized thermal model of a turkey cooking in an oven, with an interactive dashboard. |
| <img src="https://raw.githubusercontent.com/DyadLang/CoffeeMugDemo/main/assets/icon.svg" width="48"/> | [**CoffeeMugDemo**](https://github.com/DyadLang/CoffeeMugDemo) | A modular thermal simulation of espresso cooling in a cup, with optional spoon and steam subsystems. |

## Capabilities

| | Demo | Description |
|---|---|---|
| <img src="https://raw.githubusercontent.com/DyadLang/MultibodyDemo/main/assets/icon.svg" width="48"/> | [**MultibodyDemo**](https://github.com/DyadLang/MultibodyDemo) | Four planar multibody simulations: a pendulum, spring–damper, balancing robot, and car with tire slip. |
| <img src="https://raw.githubusercontent.com/DyadLang/FIRFilterComponents/main/assets/icon.svg" width="48"/> | [**FIRFilterComponents**](https://github.com/DyadLang/FIRFilterComponents) | A clocked finite impulse response filter, showing sampled signals, delay history, and discrete filtering alongside continuous dynamics. |
| <img src="https://raw.githubusercontent.com/DyadLang/CLibraryIntegration/main/assets/icon.svg" width="48"/> | [**CLibraryIntegration**](https://github.com/DyadLang/CLibraryIntegration) | Six small stages for bringing a C tire library into Julia and Dyad, including derivatives and stateful co-simulation. |
| <img src="https://raw.githubusercontent.com/DyadLang/MakieWebinar/main/assets/icon.svg" width="48"/> | [**MakieWebinar**](https://github.com/DyadLang/MakieWebinar) | Demonstrations of using Makie interactive plotting with Dyad models, including dashboards and parameter sweeps. |
