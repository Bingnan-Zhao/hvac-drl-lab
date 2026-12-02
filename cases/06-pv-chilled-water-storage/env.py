"""Gymnasium environment for Case 06: the agent charges or discharges the chilled water tank.

Every hour, day and night, the agent sets the tank command a in [-1, 1] of the coupled FMU
(HVACDRL.Case06.System: office, AHU with five VAV boxes, two air-cooled chillers, 40 m3 stratified
tank, rooftop PV; the weather and the schedules are read inside the FMU). The primary (chiller) flow
is the load flow plus a times 2.4 kg/s, so +1 charges and -1 discharges the tank at about 60 kW;
the chillers are staged inside the FMU.

Cost per hour = import x 0.2894 - export x 0.036 AUD (from 10-min means of the grid power)
+ comfort penalties while occupied (zone temperature outside 20.5-24.5 degC, humidity above 65 %).
At the end of the episode the cold left in the tank is credited at the export price / COP 3.5.
The reward subtracts the cost of a second FMU run with the tank idle (a = 0) over the same hour;
this term depends only on weather and schedule, so it does not change the optimal policy.
"""
import gymnasium as gym
import numpy as np
from gymnasium import spaces

import config
from hvacdrl.calendar import day_of_week, hour_of_day, is_weekday

K0 = 273.15
Z = range(1, config.NZ + 1)
SUB = int(round(config.DT_CONTROL / config.DT_COMM))


def occupied(t):
    h = hour_of_day(t)
    return bool(is_weekday(t)) and config.HOURS_OCC[0] <= h < config.HOURS_OCC[1]


def ahu_on(t):
    h = hour_of_day(t)
    return bool(is_weekday(t)) and config.HOURS_ON[0] <= h < config.HOURS_ON[1]


def hours_to_on(t):
    """Hours until the AHU next starts (0 while it runs)."""
    for k in range(0, 24 * 7):
        tk = t + 3600.0 * k
        if is_weekday(tk) and config.HOURS_ON[0] <= hour_of_day(tk) < config.HOURS_ON[1]:
            return float(k)
    return 168.0


class Hour:
    """Run one hour of a plant in 10-min sub-steps; energy and cost from the sub-step means."""

    @staticmethod
    def run(plant, a, occ):
        imp = exp = 0.0
        acc = None
        for _ in range(SUB):
            mean, end = plant.step([a], config.DT_COMM, config.DT_COMM)
            pg = mean["PGri"]
            imp += max(pg, 0.0) * config.DT_COMM / 3.6e6
            exp += max(-pg, 0.0) * config.DT_COMM / 3.6e6
            acc = {k: v / SUB for k, v in mean.items()} if acc is None else {k: acc[k] + v / SUB for k, v in mean.items()}
        t_exc = phi_exc = 0.0
        if occ:
            t_exc = sum(max(acc[f"TZon[{i}]"] - K0 - config.TZON_HIGH, 0.0)
                        + max(config.TZON_LOW - (acc[f"TZon[{i}]"] - K0), 0.0) for i in Z)
            phi_exc = sum(max(acc[f"phiZon[{i}]"] - config.PHI_MAX, 0.0) for i in Z)
        money = config.PRICE_IMPORT * imp - config.PRICE_EXPORT * exp
        cost = money + config.TZON_WEIGHT * t_exc + config.PHI_WEIGHT * phi_exc
        return dict(mean=acc, end=end, imp=imp, exp=exp, money=money, t_exc=t_exc, phi_exc=phi_exc, cost=cost)


class TankEnv(gym.Env):
    metadata = {"render_modes": []}

    def __init__(self, weather, start_day=None, plant_factory=None, with_reference=True):
        super().__init__()
        self.w, self.fixed_start = weather, start_day
        self._factory = plant_factory or self._fmu
        self.with_reference = with_reference
        self.plant = self._factory()
        self.ref = self._factory() if with_reference else None
        self.failures = 0
        self.action_space = spaces.Box(-1.0, 1.0, shape=(1,), dtype=np.float32)
        self.observation_space = spaces.Box(-np.inf, np.inf, shape=(24,), dtype=np.float32)

    @staticmethod
    def _fmu():
        from hvacdrl.fmu_plant import FMUPlant
        return FMUPlant(config.FMU_FILE, config.FMU_INPUTS, config.FMU_OUTPUTS, new_instance_on_reset=True,
                        comm_step=config.FMU_COMM_STEP, tolerance=config.FMU_TOLERANCE)

    # ------------------------------------------------------------------ helpers
    def soc(self, state=None):
        s = state or self.state
        return s["ETan"] / 3.6e6 / config.E_TAN_MAX

    def limit(self, a):
        """Ignore charging a full tank and discharging an empty one."""
        a = float(np.clip(a, -1.0, 1.0))
        soc = self.soc()
        if a > 0 and soc >= config.SOC_FULL:
            return 0.0
        if a < 0 and soc <= config.SOC_EMPTY:
            return 0.0
        return a

    def _obs(self):
        t = self.plant.t
        h = hour_of_day(t)
        s, last = self.state, self.last
        hg = [float(self.w.HGlo(t + 3600.0 * k)) / 1000.0 for k in (0, 1, 2, 3, 6)]
        return np.array([
            np.sin(2 * np.pi * h / 24), np.cos(2 * np.pi * h / 24),
            1.0 if is_weekday(t) else 0.0, min(hours_to_on(t), 48.0) / 24.0,
            1.0 if occupied(t) else 0.0,
            (float(self.w.TOut(t)) - 24.0) / 6.0, (float(np.mean(self.w.TOut(t + 3600.0 * np.arange(1, 7)))) - 24.0) / 6.0,
            *hg,
            self.soc(), (s["TTanTop"] - K0 - 9.0) / 3.0, (s["TTanBot"] - K0 - 9.0) / 3.0,
            last["PGri"] / 1e5, last["PPV"] / 1e5, last["PLoa"] / 1e5, last["QCoi"] / 1e5,
            s["nChiOn"] / 2.0, (max(s[f"TZon[{i}]"] for i in Z) - K0 - 24.0),
            (s["TCHWSup"] - K0 - 6.0) / 2.0, self.prev_a,
            (self.t_end - t) / (config.EPISODE_DAYS * 86400.0),
        ], dtype=np.float32)

    def _hour(self, a):
        t = self.plant.t
        occ = occupied(t)
        a = self.limit(a)
        r = Hour.run(self.plant, a, occ)
        rr = Hour.run(self.ref, 0.0, occ) if self.ref is not None else dict(cost=0.0, money=0.0, imp=0.0, exp=0.0, end=None)
        self.state, self.last = r["end"], r["mean"]
        if rr["end"] is not None:
            self.state_ref = rr["end"]
        m = r["mean"]
        row = dict(time=t, day=int(t // 86400), hour=hour_of_day(t), weekday=int(is_weekday(t)), occ=int(occ),
                   a=a, TOut=m["TOut"] - K0, HGlo=float(self.w.HGlo(t)),
                   PPV_kW=m["PPV"] / 1e3, PLoa_kW=m["PLoa"] / 1e3, PHVAC_kW=m["PHVAC"] / 1e3, PChi_kW=m["PChi"] / 1e3,
                   PGri_kW=m["PGri"] / 1e3, QChi_kW=m["QChi"] / 1e3, QCoi_kW=m["QCoi"] / 1e3,
                   imp_kWh=r["imp"], exp_kWh=r["exp"], money_AUD=r["money"], cost_AUD=r["cost"],
                   TZon_exc_Kh=r["t_exc"], phi_exc_h=r["phi_exc"],
                   ETan_kWh=self.state["ETan"] / 3.6e6, SOC=self.soc(), TTanTop=self.state["TTanTop"] - K0,
                   TTanBot=self.state["TTanBot"] - K0, TCHWSup=m["TCHWSup"] - K0, nChiOn=m["nChiOn"],
                   mSec=m["mSec"], mPri=m["mPri"],
                   imp_ref_kWh=rr["imp"], exp_ref_kWh=rr["exp"], money_ref_AUD=rr["money"], cost_ref_AUD=rr["cost"])
        for i, z in zip(Z, config.ZONES):
            row[f"TZon_{z}"] = m[f"TZon[{i}]"] - K0
            row[f"phi_{z}"] = m[f"phiZon[{i}]"]
        self.trajectory.append(row)
        self.prev_a = a
        return r["cost"], rr["cost"]

    # ---------------------------------------------------------------------- API
    def reset(self, seed=None, options=None):
        super().reset(seed=seed)
        for _ in range(5):
            try:
                return self._reset_once()
            except Exception as err:  # solver failure during initialisation: reload and retry
                self._reload(err)
        raise RuntimeError("plant failed repeatedly at reset")

    def _reset_once(self):
        day = self.fixed_start if self.fixed_start is not None else int(self.np_random.choice(config.TRAIN_START_DAYS))
        t0 = day * 86400.0
        self.t_end = t0 + config.EPISODE_DAYS * 86400.0
        self.trajectory = []
        y0 = self.plant.reset(t0, [0.0])
        if self.ref is not None:
            self.ref.reset(t0, [0.0])
        self.state = dict(y0)
        self.state_ref = dict(y0)
        self.last = dict(y0)
        self.prev_a = 0.0
        return self._obs(), {}

    def _reload(self, err):
        self.failures += 1
        print(f"[warning] plant failed at t = {self.plant.t:.0f} s ({err}); episode truncated "
              f"({self.failures} so far)", flush=True)
        for p in (self.plant, self.ref):
            if p is None:
                continue
            try:
                p.close()
            except Exception:
                pass
        self.plant = self._factory()
        self.ref = self._factory() if self.with_reference else None

    def end_value(self):
        """Value (AUD) of the cold left in the tank minus that of the reference run."""
        e = self.state["ETan"] / 3.6e6
        e_ref = self.state_ref["ETan"] / 3.6e6 if self.ref is not None else 0.0
        return config.TANK_END_VALUE * (e - e_ref)

    def step(self, action):
        a = float(np.asarray(action, dtype=float).ravel()[0])
        try:
            cost, cost_ref = self._hour(a)
        except Exception as err:  # solver failure: reload the FMUs and end this episode (logged)
            self._reload(err)
            return np.zeros(self.observation_space.shape, dtype=np.float32), 0.0, False, True, {"failure": True}
        terminated = self.plant.t >= self.t_end - 1
        reward = -(cost - cost_ref) / config.COST_SCALE
        if terminated:
            reward += self.end_value() / config.COST_SCALE
        return self._obs(), float(reward), terminated, False, {}

    def close(self):
        for p in (self.plant, self.ref):
            if p is not None:
                p.close()
