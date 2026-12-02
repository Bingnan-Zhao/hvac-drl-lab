"""Case 06 benchmarks on the FMU: tank idle, night charging, PV-surplus rule (tuned on the validation
weeks) and the perfect-foresight DP, for the test weeks (and the validation weeks).

    python benchmarks.py            -> results\benchmarks.csv, results\trajectory_<policy>_<week>.csv
"""
import itertools
import time

import pandas as pd

import config
import oracle
from env import TankEnv
from rules import PVSurplus, TimeWindows, kpis, no_tank, rollout


def run(env, policy):
    df = rollout(env, policy)
    return df, kpis(df, env)


def tune_pv_rule(weather):
    """Grid search of the PV-surplus rule on the validation weeks (lowest total cost)."""
    best, rows = None, []
    for imp_kW, gain in itertools.product([0.0, 5.0, 10.0, 20.0], [0.5, 1.0, 2.0, 4.0]):
        rule = PVSurplus(import_kW=imp_kW, gain=gain)
        tot = 0.0
        for d in config.VAL_START_DAYS:
            env = TankEnv(weather, start_day=d)
            _, k = run(env, rule)
            tot += k["saving_vs_idle_AUD"]
            env.close()
        rows.append(dict(import_kW=imp_kW, gain=gain, saving_val_AUD=tot))
        print(f"  PV rule import_kW={imp_kW:4.0f} gain={gain:3.1f}: saving on validation weeks {tot:7.2f} AUD", flush=True)
        if best is None or tot > best[0]:
            best = (tot, rule)
    pd.DataFrame(rows).to_csv(config.RESULTS_DIR / "pv_rule_tuning.csv", index=False)
    return best[1]


def main():
    config.RESULTS_DIR.mkdir(exist_ok=True)
    w = config.load_weather()
    tic = time.perf_counter()
    print("Tuning the PV-surplus rule on the validation weeks ...", flush=True)
    pv_rule = tune_pv_rule(w)
    print(f"Best: {pv_rule}\n", flush=True)
    weeks = dict(config.TEST_START_DAYS, **{f"val{i + 1}": d for i, d in enumerate(config.VAL_START_DAYS)})
    out = []
    for week, day in weeks.items():
        env = TankEnv(w, start_day=day)
        dp_policy, idle_df, k_cal, v = oracle.solve(env)
        # check of the quasi-steady chiller model on the idle week
        pred = oracle.chiller_power(idle_df.QChi_kW.to_numpy(), idle_df.TOut.to_numpy(), k_cal)
        err = (pred - idle_df.PChi_kW.to_numpy())
        print(f"[{week}] chiller model: calibration factor {k_cal:.3f}, hourly RMSE {((err ** 2).mean()) ** 0.5:.2f} kW; "
              f"DP estimate {v:.1f} AUD (energy cost minus end value, tank model)", flush=True)
        for name, pol in [("idle", no_tank), ("night", TimeWindows()), ("pv_rule", pv_rule), ("dp", dp_policy)]:
            df, k = run(env, pol)
            df.to_csv(config.RESULTS_DIR / f"trajectory_{name}_{week}.csv", index=False)
            out.append(dict(week=week, start_day=day, policy=name, **k))
            print(f"  {name:8s}: cost {k['cost_AUD']:7.2f} AUD, saving vs idle {k['saving_vs_idle_AUD']:6.2f} AUD, "
                  f"import {k['import_kWh']:5.0f}, export {k['export_kWh']:5.0f} kWh, comfort {k['TZon_exc_Kh']:.2f} K.h, "
                  f"end store {k['ETan_end_kWh']:4.0f} kWh", flush=True)
        env.close()
    res = pd.DataFrame(out)
    res.to_csv(config.RESULTS_DIR / "benchmarks.csv", index=False)
    print(f"\nFMU failures: see warnings above. Total time {(time.perf_counter() - tic) / 60:.1f} min")
    piv = res.pivot(index="policy", columns="week", values="saving_vs_idle_AUD").round(2)
    print("\nSaving vs tank idle (AUD per week):\n" + piv.to_string())


if __name__ == "__main__":
    main()
