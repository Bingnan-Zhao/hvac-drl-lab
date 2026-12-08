# Case 06 — Chilled water storage with rooftop PV under a flat tariff

**With rooftop solar on the roof, when should a building charge its chilled water tank?**
A simulated two-storey office in Brisbane has about 117 kWp of PV on the roof, two air-cooled
chillers and a 40 m³ stratified chilled water tank. Electricity costs the same all day
(0.2894 AUD/kWh), but PV sent to the grid earns only 0.036 AUD/kWh. Every hour a soft
actor-critic (SAC) agent decides whether to charge or discharge the tank. It is trained
**directly on the FMU** of the coupled model: five MixedAir zones, the AHU and VAV boxes,
the chiller plant, the tank and the PV, all in Modelica.

The usual rule, charging at night, makes the bill **higher**: night power is bought at
the full price, and part of the afternoon power it saves would have come from PV anyway.
A simple rule that charges only with PV that would otherwise be exported saves 25.0 and
21.3 AUD per week in the two test weeks. The agent saves **36.7 and 34.1 AUD per week**
(10.6 % and 6.8 % of the bill), about the same as a perfect-foresight schedule
(37.3 and 33.1 AUD). Comfort is the same for all controllers. The ranking holds when the
feed-in tariff is raised to 0.06 AUD/kWh.

![KPIs](results/fig_kpis.png)

---

## 1. Problem

| | |
|---|---|
| Building | Simulated two-storey office (not a real building), 40 × 25 m (2 000 m²), Brisbane; five zones (north, south, east, west, core; the two floors of each orientation are combined); Low-E double glazing, north shading; occupied on weekdays, AHU on 06:00–18:00 |
| Air side | One AHU (wet coil 150 kW, variable-speed fan 7.5 kg/s) and five VAV boxes with electric reheat; supply air temperature reset as in ASHRAE Guideline 36 |
| Chiller plant | 2 × 60 kW air-cooled chillers (York YCAL performance curves scaled to 60 kW), one variable-speed primary pump each; constant-head secondary pump |
| Storage | 40 m³ stratified tank (`Buildings.Fluid.Storage.Stratified`, 10 layers, outdoors), 6/12 °C, about 280 kWh, a quarter of a hot day's cooling; it is also the decoupler between the primary and secondary loops |
| PV | About 117 kWp, facing north, 20° tilt (`PVSimpleOriented`) |
| Other loads | Lighting and equipment 39 kW while occupied, 8 kW otherwise |
| Tariff | Import 0.2894 AUD/kWh (AER default market offer 2026–27, Energex small business, flat rate); export 0.036 AUD/kWh (QCA, south-east Queensland small-business average); sensitivity at 0.06 AUD/kWh. No daily or demand charge |
| Stored energy | The cold left in the tank at the end of the week is credited at the export price / COP 3.5 (see §6) |
| Test weeks | Summer 1–7 January (hottest week of the weather file), autumn 26 March – 1 April; Sunday to Saturday |
| Validation weeks | 22–28 January and 29 October – 4 November |
| Training | The other weeks from October to April |

**Baselines**

* *No storage* — the tank is idle; the chillers follow the load.
* *Night charging* — charge at full rate from 00:00 to 06:00 before each working day;
  discharge at full rate from 13:00 to 18:00.
* *PV-surplus rule* — charge in proportion to the PV exported in the previous hour;
  discharge at full rate while the AHU runs and the building imports more than 5 kW.
  The threshold and the gain were chosen by grid search on the validation weeks.
* *Perfect foresight* — dynamic programming over the stored energy (10 kWh grid),
  knowing the whole week. It uses the week without storage from the FMU and a
  quasi-steady model of the chillers (the York curves, calibrated on the FMU, hourly
  RMSE 0.02 kW). The resulting policy table is then run on the FMU in closed loop like
  any other controller. It is a near-optimal reference, not the exact optimum of the FMU.

## 2. Modelica model

| `HVACDRL.Case06.System` (exported as FMU) |
|---|
| ![System](figures/modelica_System.png) |

| `HVACDRL.Case06.Plant` (chillers, pumps, tank) |
|---|
| ![Plant](figures/modelica_Plant.png) |

| `HVACDRL.Case06.AirSystem` (AHU, five VAV boxes, five zones, Guideline 36 reset) |
|---|
| ![AirSystem](figures/modelica_AirSystem.png) |

| `HVACDRL.Case06.Zone` (one MixedAir zone with internal gains and sensors) |
|---|
| ![Zone](figures/modelica_Zone.png) |

The air side reuses the VAV box and the Guideline 36 reset of
[Case 05](../05-vav-g36/), extended to five zones.

**Input.** One tank command `yTan` (−1 to 1).

**How the command works.**
* The primary (chiller) flow set point is the measured secondary (load) flow plus
  `yTan` × 2.4 kg/s. The difference flows through the tank: +1 charges at about 60 kW,
  −1 discharges at about 60 kW, 0 leaves the tank idle.
* The chillers are staged inside the model on the primary flow, with hysteresis. The
  staging is triggered by a continuous variable, so it reacts to input changes at the
  communication points.

**Start-up.** The AHU and secondary pump on signal is ramped over 5 min, and the reheat
coils have a small heat capacity. Without these the model can fail on cold mornings, when
the reheat starts at almost zero air flow.

**Outputs.** Grid, PV and building power; chiller and HVAC power; stored energy and tank
top and bottom temperatures; chilled water supply temperature; primary and secondary
flow; number of chillers on; coil load; zone temperatures and humidity; outdoor
temperature.

**FMU check.**
* *Speed.* With 10-s communication steps (see Notes), one training step (one hour for the
  two FMU instances, the agent's plant and the reference without storage, plus the SAC
  update) takes about 0.42 s, so a week takes about 70 s.
* *Agreement with the Modelica simulation.* For the week without storage the FMU and the
  Modelica simulation agree within 0.1 %.

## 3. RL formulation

| | |
|---|---|
| Plant in the loop | The coupled FMU (FMI 2.0 co-simulation) via fmpy; each hour is run as six 10-min sub-steps, each with 10-s communication steps |
| Decision step | 1 h, all 168 hours of the week |
| Action (1, continuous) | Tank command −1 (full discharge) to +1 (full charge); ignored when charging a full or discharging an empty tank |
| Observation (24) | Hour of day (sin/cos); working day; hours until the AHU starts; occupied; outdoor temperature now and mean of the next 6 h; solar irradiance now and in 1, 2, 3 and 6 h; state of charge; tank top and bottom temperatures; grid, PV, building power and coil load in the last hour; chillers on; highest zone temperature; chilled water supply temperature; previous action; time left in the week |
| Reward | −[(electricity cost + penalties) − (the same for a second FMU run without storage)] per hour; stored-energy credit at the end of the week |
| Penalties | While occupied: 1 AUD per K·h outside 20.5–24.5 °C and 2 AUD per unit of relative humidity × h above 65 %, summed over the zones |
| Algorithm | SAC (Stable-Baselines3), γ = 0.99, 256 × 256 networks, 100 000 steps, 2 seeds; the policy with the best validation result is kept |
| Training time | About 11.6 h per seed on a desktop CPU (both seeds in parallel) |

**Why subtract the cost without storage.** The second FMU run sees the same weather and
schedules with the tank idle. Its cost does not depend on the agent, so subtracting it
does not change the optimal policy, but it removes the large weather-driven swings from
the reward.

## 4. Results (test weeks, all on the FMU)

**Summer week, 1–7 January**

| Controller | Bill (AUD) | Saving vs no storage (AUD) | Import (kWh) | Export (kWh) | PV self-consumption | Chiller energy (kWh) | Comfort (K·h) | Max. supply water, occupied |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| No storage | 347.3 | — | 1 423 | 1 791 | 63.7 % | 1 481 | 0 | 6.1 °C |
| Night charging | 362.5 | −14.3 | 1 485 | 1 865 | 62.2 % | 1 466 | 0 | 8.0 °C |
| PV-surplus rule | 325.5 | 25.0 | 1 321 | 1 578 | 68.0 % | 1 586 | 0 | 8.9 °C |
| DRL (SAC), seed 0 | 312.2 | 36.5 | 1 275 | 1 577 | 68.0 % | 1 542 | 0 | 8.3 °C |
| **DRL (SAC), seed 1** | **313.2** | **36.8** | 1 273 | 1 538 | 68.8 % | 1 579 | 0 | 8.7 °C |
| Perfect foresight | 312.9 | 37.3 | 1 275 | 1 558 | 68.4 % | 1 562 | 0 | 8.1 °C |

**Autumn week, 26 March – 1 April**

| Controller | Bill (AUD) | Saving vs no storage (AUD) | Import (kWh) | Export (kWh) | PV self-consumption | Chiller energy (kWh) | Comfort (K·h) | Max. supply water, occupied |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| No storage | 503.9 | — | 1 834 | 746 | 75.9 % | 1 125 | 0 | 6.2 °C |
| Night charging | 515.1 | −10.4 | 1 880 | 800 | 74.1 % | 1 115 | 0 | 8.2 °C |
| PV-surplus rule | 485.8 | 21.3 | 1 747 | 545 | 82.4 % | 1 232 | 0 | 9.0 °C |
| DRL (SAC), seed 0 | 472.2 | 33.3 | 1 702 | 561 | 81.9 % | 1 174 | 0 | 8.0 °C |
| **DRL (SAC), seed 1** | **470.6** | **34.9** | 1 694 | 542 | 82.5 % | 1 185 | 0 | 8.4 °C |
| Perfect foresight | 473.7 | 33.1 | 1 704 | 542 | 82.5 % | 1 196 | 0 | 7.9 °C |

The saving also includes the stored-energy credit (1–3 AUD). No controller causes any
comfort or humidity penalty. Using the tank raises the chilled water supply temperature
while it discharges, by up to 2.6 K for the agent.

![The summer test week](results/fig_week.png)

**Night charging costs money.** With a flat tariff, cold made at night is bought at the
full import price. During the day, part of the chiller power it saves would have been
covered by PV, which is then exported at 0.036 AUD/kWh instead.

**What pays is storing PV that would be exported.** On Sunday, when the building is
empty, all the PV goes to the grid; the PV rule, the agent and perfect foresight charge
the tank then and empty it on Monday morning. On working days, the PV surplus around midday is
small, and the agent charges in those hours and discharges in the late afternoon, when
PV falls and the building would otherwise import. The PV-surplus rule does the same in
principle but reacts one hour late, discharges whenever the building imports, and fills
the tank on Saturday, when the cold cannot be used before the next Sunday refills it.

**Agent vs perfect foresight.** Averaged over the two seeds, the agent saves 98 % (summer)
and 103 % (autumn) of the perfect-foresight saving. This does not mean it beats the optimum: the perfect-foresight schedule comes
from a quasi-steady model and loses money on one day of the summer week (Thursday,
−7.3 AUD), and it charges on Saturday like the rule. The fair reading is that the agent
reaches the level of the near-optimal reference.

**Higher feed-in tariff.** At 0.06 AUD/kWh, storing PV is worth less, and the rule,
the agent and perfect foresight save 3–4 AUD per week less. The agent, trained at
0.036 AUD/kWh and not retrained, saves 32.4 and 30.5 AUD (97 % and 102 % of perfect
foresight, which is re-solved for the new price); the PV-surplus rule 22.0 and 18.6;
night charging still costs more than no storage.

![Training](results/fig_training.png)

The agent passes the PV-surplus rule and the perfect-foresight reference on the
validation weeks after about 10 000 steps. On the validation weeks it is about 17 % above
perfect foresight, more than on the test weeks; these weeks were also used to pick the
best policy, so the test weeks are the fair comparison.

## 5. How to use

```bash
pip install -r ../../requirements.txt

# Run the trained agent (or a rule) on the FMU for one week
python run_policy.py                      # SAC, summer test week
python run_policy.py --policy pv          # PV-surplus rule
python run_policy.py --policy night       # night charging
python run_policy.py --policy none        # tank idle
python run_policy.py --start-day 84       # autumn test week (day of year of a Sunday)

# Train your own agent on the FMU (about 11.6 h per seed)
python train.py --steps 100000 --seed 0

# Benchmarks, export-price sensitivity, figures
python benchmarks.py
python sensitivity.py 0.06
python make_figures.py
```

The FMU contains Windows 64-bit binaries.

| File | Content |
|---|---|
| `config.py` | Tariff, tank, comfort limits, test, validation and training weeks |
| `env.py` | Gymnasium environment around the FMU (two instances: agent and no storage) |
| `rules.py` | Night-charging and PV-surplus rules, episode runner and KPIs |
| `oracle.py` | Perfect-foresight benchmark (dynamic programming on a quasi-steady chiller model) |
| `benchmarks.py` | Runs the rules and the perfect-foresight schedule on the FMU (and tunes the PV rule) |
| `train.py` | SAC training template |
| `run_policy.py` | Run a trained policy or a rule on the FMU and print KPIs |
| `sensitivity.py` | Re-runs all controllers at another feed-in tariff |
| `make_figures.py` | Figures from the saved results (the week figure also needs the hourly trajectories, which are not included) |
| `results/` | Trained SAC models (2 seeds), KPIs, figures |
| `fmu/Case06_System.fmu` | The coupled model as FMU (FMI 2.0 co-simulation, win64) |

## 6. Notes and limitations

* **Stored energy at the end of the week.** The week starts on Sunday with an empty tank
  and ends on Saturday night. On the next Sunday the PV exports 370–740 kWh, while filling
  the tank takes about 80 kWh of electricity, so cold left on Saturday night is worth only
  the export price / COP. Valued at the import price instead, the controllers that end
  with a full tank would gain about 20 AUD per week: perfect foresight would rank above
  the agent and the PV-surplus rule would draw level with it.
* **Tariff.** A small-business flat rate is used as a reference; larger buildings have
  negotiated tariffs with time-of-use prices and demand charges, which would change the
  best strategy (see [Case 04](../04-chilled-water-storage/)). No daily supply charge.
* **Forecasts.** The agent sees the solar irradiance up to 6 h ahead without error, and
  perfect foresight knows the whole week.
* **Model.** The two floors of each orientation are combined into one zone; reheat is
  electric; the chiller curves are those of a US product scaled to 60 kW, not an
  Australian unit.
* **Numerics.** The FMU is run with a new instance at every reset (`fmi2Reset` does not
  restart sampled blocks such as the supply air temperature reset), communication steps of
  10 s within each 10-min sub-step, and a solver tolerance of 1e-6. With longer steps or
  the default tolerance a few runs fail at AHU start or stop; the results change by less
  than 0.1 %. During training, with the exploratory actions of SAC, 4 of about 600
  episodes per seed still stopped at an AHU start or stop and were cut short; no test,
  validation or benchmark run failed.
* **Scope.** One building, one tank size, two test weeks.
