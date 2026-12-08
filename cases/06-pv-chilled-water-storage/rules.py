"""Rule-based tank control, episode runner and KPIs for Case 06.

A rule maps the environment state at the start of each hour to the tank command a in [-1, 1].
"""
from dataclasses import dataclass

import pandas as pd

import config
from env import ahu_on
from hvacdrl.calendar import hour_of_day, is_weekday

CHARGE_KW_ELEC = 17.0   # electric power of one chiller charging at the maximum rate (about 60 kW_th / COP 3.5)


def no_tank(env, obs=None):
    """Reference: tank idle."""
    return 0.0


@dataclass
class PVSurplus:
    """Charge with PV that would otherwise be exported; discharge while importing and the AHU runs.

    The charge rate follows the export of the previous hour (the extra chiller power should not exceed it);
    discharging starts when the import of the previous hour exceeds ``import_kW``.
    """
    import_kW: float = 5.0
    gain: float = 1.0

    def __call__(self, env, obs=None):
        pg = env.last["PGri"] / 1e3   # kW, mean of the previous hour (negative = export)
        t = env.plant.t
        if pg < 0:
            return min(1.0, self.gain * (-pg) / CHARGE_KW_ELEC)
        if pg > self.import_kW and ahu_on(t):
            return -1.0
        return 0.0


def tuned_pv_rule():
    """PV-surplus rule with the parameters chosen by benchmarks.py on the validation weeks
    (results/pv_rule_tuning.csv); falls back to import_kW=5, gain=2 if the file is missing."""
    import csv
    import config
    f = config.RESULTS_DIR / "pv_rule_tuning.csv"
    if not f.exists():
        return PVSurplus(import_kW=5.0, gain=2.0)
    rows = list(csv.DictReader(open(f)))
    best = max(rows, key=lambda r: float(r["saving_val_AUD"]))
    return PVSurplus(import_kW=float(best["import_kW"]), gain=float(best["gain"]))


@dataclass
class TimeWindows:
    """Charge in a fixed window (weekdays and Sunday, before the AHU starts), discharge in a fixed afternoon window."""
    charge: tuple = (0, 6)
    discharge: tuple = (13, 18)

    def __call__(self, env, obs=None):
        t = env.plant.t
        h = hour_of_day(t)
        tomorrow_workday = is_weekday(t + 6 * 3600.0)   # nights before Monday-Friday
        if self.charge[0] <= h < self.charge[1] and tomorrow_workday and is_weekday(t + 3600.0 * (self.charge[1] - h)):
            return 1.0
        if self.discharge[0] <= h < self.discharge[1] and is_weekday(t):
            return -1.0
        return 0.0


def rollout(env, policy):
    obs, _ = env.reset()
    done = False
    while not done:
        obs, _, term, trunc, _ = env.step([policy(env, obs)])
        done = term or trunc
    return pd.DataFrame(env.trajectory)


def kpis(df, env=None):
    h = config.DT_CONTROL / 3600
    out = dict(
        cost_AUD=float(df.cost_AUD.sum()),
        money_AUD=float(df.money_AUD.sum()),
        import_kWh=float(df.imp_kWh.sum()), export_kWh=float(df.exp_kWh.sum()),
        PV_kWh=float(df.PPV_kW.sum() * h), load_kWh=float(df.PLoa_kW.sum() * h),
        HVAC_kWh=float(df.PHVAC_kW.sum() * h), chiller_kWh=float(df.PChi_kW.sum() * h),
        cooling_kWh=float(df.QChi_kW.sum() * h),
        TZon_exc_Kh=float(df.TZon_exc_Kh.sum()), phi_exc_h=float(df.phi_exc_h.sum()),
        money_ref_AUD=float(df.money_ref_AUD.sum()), cost_ref_AUD=float(df.cost_ref_AUD.sum()),
        ETan_end_kWh=float(df.ETan_kWh.iloc[-1]),
    )
    out["self_consumption_pct"] = 100 * (out["PV_kWh"] - out["export_kWh"]) / max(out["PV_kWh"], 1e-9)
    out["COP_week"] = out["cooling_kWh"] / max(out["chiller_kWh"], 1e-9)
    if env is not None:
        out["end_value_AUD"] = env.end_value()
        out["saving_vs_idle_AUD"] = out["cost_ref_AUD"] - out["cost_AUD"] + out["end_value_AUD"]
    occ = df[df.occ == 1]
    out["max_TZon"] = float(occ[[f"TZon_{z}" for z in config.ZONES]].max().max()) if len(occ) else float("nan")
    out["max_TCHWSup_occ"] = float(occ.TCHWSup.max()) if len(occ) else float("nan")
    return out
