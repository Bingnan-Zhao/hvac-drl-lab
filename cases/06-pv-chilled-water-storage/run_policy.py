"""Template: run the trained agent (or a rule) on the coupled FMU for one week and print the KPIs.

    python run_policy.py                         # trained SAC, summer test week (1-7 January)
    python run_policy.py --policy pv             # PV-surplus rule
    python run_policy.py --policy night          # night charging
    python run_policy.py --policy none           # tank idle
    python run_policy.py --start-day 84          # autumn test week (26 March - 1 April; day of year of a Sunday)

The FMU contains Windows 64-bit binaries.
"""
import argparse

import config
from env import TankEnv
from rules import TimeWindows, kpis, no_tank, rollout, tuned_pv_rule


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--policy", choices=["sac", "pv", "night", "none"], default="sac")
    ap.add_argument("--model", default=str(config.RESULTS_DIR / "sac_case06_seed0.zip"))
    ap.add_argument("--start-day", type=int, default=config.TEST_START_DAYS["summer"])
    args = ap.parse_args()

    env = TankEnv(config.load_weather(), start_day=args.start_day)
    if args.policy == "sac":
        from stable_baselines3 import SAC
        model = SAC.load(args.model, device="cpu")
        policy = lambda e, o: model.predict(o, deterministic=True)[0][0]  # noqa: E731
    else:
        policy = {"pv": tuned_pv_rule(), "night": TimeWindows(), "none": no_tank}[args.policy]
    df = rollout(env, policy)
    k = kpis(df, env)
    env.close()
    print(f"policy: {args.policy} {policy if args.policy != 'sac' else ''}, start day {args.start_day}")
    for name, v in k.items():
        print(f"{name:>22s}: {v:10.2f}")
    day = df[(df.day == df.day.iloc[0] + 1)]   # Monday
    print("\nMonday, hour by hour:")
    print(day[["hour", "a", "PPV_kW", "PLoa_kW", "PGri_kW", "QChi_kW", "QCoi_kW", "ETan_kWh", "TCHWSup"]].round(1).to_string(index=False))


if __name__ == "__main__":
    main()
