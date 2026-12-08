"""Export-price sensitivity for Case 06: every policy re-run on the test weeks with a higher feed-in tariff.

    python sensitivity.py [price]      (default config.PRICE_EXPORT_SENSITIVITY = 0.06 AUD/kWh)

The rules and the SAC agents are applied unchanged (the agents were trained at 0.036 AUD/kWh and do not
observe the price); the DP is solved again for the new price. The cold left in the tank is valued at the
new export price / COP. Results: results/sensitivity_export_<price>.csv
"""
import glob
import sys
import time

import pandas as pd
from stable_baselines3 import SAC

import config
import oracle
from env import TankEnv
from rules import TimeWindows, kpis, no_tank, rollout, tuned_pv_rule


def main():
    price = float(sys.argv[1]) if len(sys.argv) > 1 else config.PRICE_EXPORT_SENSITIVITY
    config.PRICE_EXPORT = price                          # read by env.Hour.run at every step
    config.TANK_END_VALUE = price / config.COP_REF        # read by env.end_value
    tag = f"{price:.3f}".replace(".", "p")
    w = config.load_weather()
    pv_rule = tuned_pv_rule()          # parameters tuned at 0.036 AUD/kWh (benchmarks.py, results/pv_rule_tuning.csv)
    agents = {}
    for path in sorted(glob.glob(str(config.RESULTS_DIR / "sac_case06_seed*.zip"))):
        seed = path.split("seed")[-1].split(".")[0]
        m = SAC.load(path, device="cpu")
        agents[f"sac_seed{seed}"] = (lambda mm: (lambda e, o: mm.predict(o, deterministic=True)[0][0]))(m)
    tic = time.perf_counter()
    rows = []
    print(f"Export price {price:.3f} AUD/kWh (import {config.PRICE_IMPORT:.4f}); end value {config.TANK_END_VALUE:.4f} AUD/kWh_th",
          flush=True)
    for week, day in config.TEST_START_DAYS.items():
        env = TankEnv(w, start_day=day)
        idle_df, k_cal = oracle.forecast(env)
        C = oracle.hourly_costs(idle_df, k_cal, price)
        _, table = oracle.dp(C, end_value=config.TANK_END_VALUE)
        dp_policy = oracle.DPPolicy(table, env.t_end - config.EPISODE_DAYS * 86400.0)
        policies = [("idle", no_tank), ("night", TimeWindows()), ("pv_rule", pv_rule), ("dp", dp_policy)] + list(agents.items())
        for name, pol in policies:
            df = rollout(env, pol)
            df.to_csv(config.RESULTS_DIR / f"trajectory_sens{tag}_{name}_{week}.csv", index=False)
            k = kpis(df, env)
            rows.append(dict(week=week, policy=name, export_price=price, **k))
            print(f"  [{week}] {name:9s}: saving vs idle {k['saving_vs_idle_AUD']:6.2f} AUD, cost {k['cost_AUD']:7.2f}, "
                  f"comfort {k['TZon_exc_Kh']:.2f} K.h, max supply {k['max_TCHWSup_occ']:.1f} degC, "
                  f"end store {k['ETan_end_kWh']:4.0f} kWh", flush=True)
        env.close()
    res = pd.DataFrame(rows)
    res.to_csv(config.RESULTS_DIR / f"sensitivity_export_{tag}.csv", index=False)
    sav = res.pivot(index="policy", columns="week", values="saving_vs_idle_AUD")
    sac = [p for p in sav.index if p.startswith("sac")]
    if sac:
        sav.loc["sac_mean"] = sav.loc[sac].mean()
    order = [p for p in ["idle", "night", "pv_rule"] + sac + ["sac_mean", "dp"] if p in sav.index]
    sav = sav.reindex(order)
    print(f"\nSaving vs tank idle at export {price:.3f} AUD/kWh (AUD per week):\n" + sav.round(2).to_string())
    print("\nShare of the DP saving (%):\n" + (100 * sav / sav.loc["dp"]).round(0).to_string())
    print(f"\nDone in {(time.perf_counter() - tic) / 60:.1f} min")


if __name__ == "__main__":
    main()
