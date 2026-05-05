# **Domestic Hot Water (DHW) tank model**

------------------------------------------------------------------------

## Overview 

This repository contains a **physics-based dynamic model of a Domestic Hot**
**Water (DHW) storage tank**, implemented in **R**.

The model has been developed to simulate thermal dynamics of a hot water tank, test control strategies, and
perform simulation-based analysis within the context of **smart buildings and energy systems.**

The implementation emphasizes:

- **Transparency**

- **Physical interpretability**

- **Modularity**

- **control-oriented modelling**

The objective is not to maximize predictive accuracy through black-box approaches, 
but to provide a **clear and physically interpretable model** that  
supports research, experimentation, and control design.

The model is designed to be easily integrated into **larger energy management frameworks** and to serve as a tool for experimentation, demonstration, and documentation.

This project is part of ongoing **doctoral research** on:

- Building and energy asset modelling

- Flexibility assessment

- Predictive control strategies for energy systems
 
The model itself is **not the final objective**, but a component within a 
broader research framework.
 
---

## Model purpose and scope

The DHW tank model is designed to:

- Simulate the **thermal dynamics** of a DHW storage tank

- Represent **user-defined domestic consumption profiles**

- Capture **electrical energy consumption** of the heater

- Enable **flexibility analysis** via temperature margins and control logic

- Operate as a **stand-alone simulator** or as a **submodel**


The model is particularly suited for:

- Demand-side flexibility studies

- Control-oriented simulations (rule-based, hysteresis, MPC)

- Synthetic data generation 

- Educational use

---

## Conceptual model description

The system is modeled as a **single, well-mixed thermal storage tank**.

- **State variable**: tank temperature

- **Actuator**: electrical heater

- **External disturbance**: hot water consumption

The model operates in **discrete time**, using a fixed simulation time step.

At each time step, the model computes the evolution of tank temperature based on:

- Heating power supplied by the electrical heater

- Thermal losses due to hot water consumption

- Optional heat losses to the ambient environment

---

## Key modeling assumptions

To maintain simplicity and interpretability, the model adopts the following assumptions.

- Perfect mixing inside the tank (uniform temperature)

- Constant tank volume

- Fixed heating power when the heater is ON

- No thermal stratification

- Heat losses to ambient can be optionally included

These assumptions are consistent with **control-oriented thermal models** commonly used in academic literature.

---

## Model structure

The model consists of **three main components**.

1. Domestic Hot Water Consumption Model

2. Thermal Tank Model

3. Heater Control Logic

Each component is described below.

---

### 1. Domestic Hot Water Consumption Model

Domestic hot water demand is **externally defined through an input time series**.

The model does not internally generate consumption. Instead, the user provides 
a demand profile through the input file:

`Inputs/input_dhw.csv`

This allows the user to impose different types of consumption patterns, including:

- Measured consumption data

- Deterministic profiles

- Synthetic scenarios

- Probabilistic or stochastic demand profiles

The repository includes a helper script:

`Scripts/generate_dhw_input.R`

which can be used to **generate synthetic DHW consumption profiles** for 
testing and experimentation.

---

### 2. Thermal Tank Model

The thermal behavior of the tank is represented using a **discrete-time energy balance** solved via **implicit integration** for guaranteed numerical stability.

The system has one thermal state variable:

- `T_tank`: average tank water temperature [°C]

#### Energy contributions

At each simulation time step, the tank temperature is influenced by three **processes.**

**Heating input**: 
When the heater is active, electrical power is converted into thermal energy and increases the tank temperature.

**Hot water consumption**: 
Hot water leaving the tank is replaced by cold inlet water, producing a temperature decrease proportional to:

- the water flow rate

- the temperature difference between tank and inlet water.

**Heat losses to ambient (optional)**: 
Thermal losses between the tank and surrounding environment can also be included in the model.

This formulation ensures **energy conservation** and physically consistent thermal dynamics.
---

### 3. Heater Control Logic

The heater is controlled through a **hysteresis-based ON/OFF controller**, 
which is typical for domestic water heaters.

The heater state is determined by two temperature thresholds:

- Heater turns **ON** when `T_tank < T_min`

- Heater turns **OFF** when `T_tank > T_max`

Where:

- `T_min`: lower temperature threshold [°C]

- `T_max`: upper temperature threshold [°C]

This hysteresis band avoids excessive switching of the heater and ensures 
stable operation.

---

# Model Variables and Configuration

The model distinguishes between **inputs**, **outputs**, and **parameters**.

---

## Model inputs

Inputs represent **external signals provided to the simulation**.

Main inputs include:

- DHW consumption 

- Cold water inlet temperature

- Ambient temperature (optional)

These inputs are defined through the file:

`Inputs/input_dhw.csv`

The user can modify this file to simulate different demand scenarios.

---

## Model outputs

Simulation outputs are automatically stored in the `Outputs/` directory.

Main outputs include:

- Tank temperature trajectory

- Heater ON/OFF state

- Electrical energy consumption

- Water consumption

Outputs are saved as:

- `results_timeseries.csv` – full simulation time series

- `kpis.csv` – aggregated performance indicators

- figures generated in `Outputs/figures/`

---

## Parameters

Model parameters define the **physical characteristics of the tank** and the **simulation configuration**.

They are stored in:

`Inputs/params.csv`

Typical parameters include:

- Tank volume [L]

- Water density [kg/m³]

- Water specific heat capacity [J/kgK]

- Heater rated power [W]

- Heater efficiency

- Temperature thresholds (`T_min`, `T_max`)

- Simulation time step [s]

- Inlet water temperature [°C]

- Ambient temperature [°C]

Separating **parameters** from **inputs** allows the model to be easily adapted to different tank configurations and operating conditions.

---

## Project structure

This repository is organized as follows.

#### Main script

- **`main_dhw.R`**
Main entry point of the simulation. It loads inputs and parameters, runs the DHW tank simulation, and stores the results in the output directory.---

---

#### Functions/ – core simulation models

- `setpoint_adaptation.R`  
Implements adaptive logic for modifying control parameters during the simulation.

- `Simulate_dhw_by_days.R`  
Runs the DHW simulation over multiple days while preserving the tank thermal state between days.

- `Simulate_dhw_step.R`  
Core function that simulates a single time step of the DHW tank dynamics.

---

#### Inputs/ – model inputs and parameters

- `input_dhw.csv`  
Time series containing the **domestic hot water demand profile** and other exogenous variables.

- `params.csv`  
Physical parameters of the tank and simulation configuration.

---

#### Scripts/ – auxiliary scripts

- `generate_dhw_input.R`  
Script used to **generate synthetic DHW consumption profiles**.

- `plot_results.R`  
Generates plots and visualizations from simulation outputs.

---

#### Utils/ – helper functions

- `load_input_dhw.R`  
Loads and preprocesses the DHW input time series.

- `load_params.R`  
Loads model parameters from file.

---

#### Outputs/ – simulation results

This folder stores all simulation outputs, including:

- `results_timeseries.csv`

- `kpis.csv`

- `figures/` containing automatically generated plots.

---

## Implementation details

The model is implemented entirely in **R** following a transparent and modular structure.

Key implementation principles include:

- Explicit state updates via implicit Euler integration

- No hidden numerical solvers

- Clear separation between:

  - Parameters
  
  - Inputs
  
  - System states
  
  - Control logic

This design ensures that the model remains **easy to read, modify, and integrate** with optimization or control routines.

---

## Typical workflow

A typical simulation workflow consists of the following steps.

#### 1. Define or generate the DHW demand profile

Edit the input file: `Inputs/input_dhw.csv`
or generate synthetic demand using: `Scripts/generate_dhw_input.R`

#### 2. Configure model parameters

Define tank characteristics and simulation settings in: `Inputs/params.csv`

#### 3. Run the simulation

Execute the main script: `main_dhw.R`

#### 4. Analyze results

Simulation outputs are automatically stored in: `Outputs/`
including:

- `results_timeseries.csv`

- `kpis.csv`

- generated figures in `Outputs/figures/`
---

## Use in flexibility and control studies

A DHW tank behaves as a **short-term thermal energy storage system**.

Flexibility arises because water temperature can vary within an acceptable range without compromising hot water availability.

The heater operates under a **hysteresis-based control logic**, defined by two temperature thresholds:

- `T_min`: heater activation temperature

- `T_max`: heater deactivation temperature

This temperature band creates a **thermal energy buffer** that can be exploited for demand-side management.

Flexibility can be studied by modifying:

- the hysteresis thresholds

- the heater activation logic

- external signals that override heater operation

This enables analyses such as:

- Load shifting

- Peak shaving

- Demand response participation

- Pre-heating strategies

The model can also be integrated into higher-level frameworks such as:

- flexibility estimators

- Stackelberg game formulations

- model predictive control (MPC)

---

## Limitations

Current limitations of the model include:

- No thermal stratification

- Fixed heater efficiency

- No Legionella prevention cycles

- User comfort beyond temperature thresholds is not explicitly modeled

Extensions can be implemented if required.

---

## Authors:

- Main Author: **Ane Oleaga Cano** - doctoral researcher, University of Deusto

- Collaborator: **Roberto Garay Martinez**

---

## License and usage

This repository is intended for **research and academic use**.

If the model is used in publications or derivative work, please acknowledge the source. 

---

## Acknowledgement:

This work has received funding from the European Union’s Horizon Europe research and innovation programme under grant agreement No. 101172968. Views and opinions expressed are however those of the author(s) only and do not necessarily reflect those of the European Union or the granting authority. Neither the European Union nor the granting authority can be held responsible for them.

---

## Contact

For questions, collaborations, or extensions, feel free to open an issue in the repository.


**Last updated**: May 2026
