"""Case 06 figures from the saved results (no simulation).

    python make_figures.py [results_dir]

fig_week.png      summer test week: PV and load, stored cooling, grid power
fig_kpis.png      saving vs tank idle for both test weeks, export price 0.036 and 0.06 AUD/kWh
fig_training.png  validation saving during training (2 seeds) with the rule and DP references
"""
import json
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
import pandas as pd  # noqa: E402

RES = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / "results"
C = dict(idle="#9a9a9a", night="#8c6bb1", pv_rule="#e8603c", dp="#4a4a4a", sac="#16a37f", pv="#e0a000", load="#222222")
LBL = dict(idle="No storage", night="Night charging", pv_rule="PV-surplus rule", dp="Perfect foresight (DP)",
           sac="DRL (SAC)")
DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
plt.rcParams.update({"font.size": 11, "axes.spines.top": False, "axes.spines.right": False,
                     "axes.grid": True, "grid.color": "#e6e6e6"})


def shade_work(ax):
    for d in range(1, 6):
        ax.axvspan(d + 6 / 24, d + 18 / 24, color="#e4eef9", zorder=0, lw=0)


def week_fig():
    tr = {k: pd.read_csv(RES / f"trajectory_{k}_summer.csv") for k in ("idle", "pv_rule", "dp", "sac_seed0")}
    idle = tr["idle"]
    x = (idle.time - idle.time.iloc[0]) / 86400
    fig, ax = plt.subplots(3, 1, figsize=(12, 9.6), sharex=True, gridspec_kw=dict(height_ratios=[1, 1, 1.1], hspace=0.28))

    a = ax[0]
    shade_work(a)
    pv, load = idle.PPV_kW.to_numpy(), idle.PLoa_kW.to_numpy()
    a.fill_between(x, load, pv, where=pv > load, step="post", color=C["pv"], alpha=0.25, lw=0,
                   label="PV surplus (exported if not stored)")
    a.step(x, pv, where="post", color=C["pv"], lw=1.8, label="PV")
    a.step(x, load, where="post", color=C["load"], lw=1.4, label="Building electricity, no storage")
    a.set_ylabel("kW")
    a.legend(loc="lower left", bbox_to_anchor=(0, 0.98), ncol=3, frameon=False, fontsize=10, borderaxespad=0)
    a.set_ylim(0, max(pv.max(), load.max()) * 1.08)

    a = ax[1]
    shade_work(a)
    for k, lw in (("pv_rule", 1.6), ("dp", 1.6), ("sac_seed0", 2.2)):
        key = "sac" if k.startswith("sac") else k
        d = tr[k]
        a.plot((d.time - d.time.iloc[0]) / 86400, d.ETan_kWh.clip(lower=0), color=C[key], lw=lw, label=LBL[key])
    a.set_ylabel("Stored cooling (kWh)")
    a.set_ylim(0, 300)
    a.legend(loc="lower left", bbox_to_anchor=(0, 0.98), ncol=3, frameon=False, fontsize=10, borderaxespad=0)

    a = ax[2]
    shade_work(a)
    a.axhline(0, color="#777777", lw=0.8)
    a.step(x, idle.PGri_kW, where="post", color=C["idle"], lw=1.4, ls="--", label=LBL["idle"])
    d = tr["sac_seed0"]
    a.step((d.time - d.time.iloc[0]) / 86400, d.PGri_kW, where="post", color=C["sac"], lw=1.8, label=LBL["sac"])
    a.set_ylabel("Grid power (kW)\n+ import / − export")
    a.legend(loc="lower left", bbox_to_anchor=(0, 0.98), ncol=2, frameon=False, fontsize=10, borderaxespad=0)

    ax[2].set_xticks(np.arange(7) + 0.5)
    ax[2].set_xticklabels([f"{n} {i + 1} Jan" for i, n in enumerate(DAYS)])
    ax[2].tick_params(axis="x", length=0)
    for a in ax:
        a.set_xlim(0, 7)
    fig.suptitle("Summer test week (1\u20137 January): the tank turns PV that would be exported into chilled water for later",
                 x=0.01, ha="left", fontsize=12.5, fontweight="bold")
    fig.text(0.01, 0.005, "Shaded: AHU on (weekdays 06–18 h). Import 0.2894 AUD/kWh, export 0.036 AUD/kWh.",
             fontsize=9.5, color="#555555")
    fig.subplots_adjust(left=0.085, right=0.985, top=0.9, bottom=0.07)
    fig.savefig(RES / "fig_week.png", dpi=150)
    plt.close(fig)


def kpi_fig():
    ev = pd.read_csv(RES / "evaluation.csv")
    se = pd.read_csv(RES / "sensitivity_export_0p060.csv")
    pols = ["night", "pv_rule", "sac", "dp"]

    def table(df):
        t = df.pivot(index="policy", columns="week", values="saving_vs_idle_AUD")
        sac = t[t.index.str.startswith("sac_seed")]
        t.loc["sac"] = sac.mean()
        t.attrs["sac_min"], t.attrs["sac_max"] = sac.min(), sac.max()
        return t

    tabs = {"0.036": table(ev), "0.06": table(se)}
    fig, ax = plt.subplots(1, 2, figsize=(12, 4.6), sharey=True)
    w = 0.38
    for j, (week, title) in enumerate((("summer", "Summer week (1–7 Jan)"), ("autumn", "Autumn week (26 Mar–1 Apr)"))):
        a = ax[j]
        for i, (price, t) in enumerate(tabs.items()):
            vals = [t.loc[p, week] for p in pols]
            xs = np.arange(len(pols)) + (i - 0.5) * w
            bars = a.bar(xs, vals, w * 0.92, color=[C[p] for p in pols], alpha=1.0 if i == 0 else 0.45,
                         label=f"export {price} AUD/kWh")
            k = pols.index("sac")
            lo, hi = t.attrs["sac_min"][week], t.attrs["sac_max"][week]
            a.errorbar(xs[k], vals[k], yerr=[[vals[k] - lo], [hi - vals[k]]], color="#222222", capsize=3, lw=1)
            for n, (b, v) in enumerate(zip(bars, vals)):
                top = hi if n == k else v
                a.text(b.get_x() + b.get_width() / 2, (top + 0.8) if v >= 0 else (v - 0.8), f"{v:.1f}",
                       ha="center", va="bottom" if v >= 0 else "top", fontsize=8.5)
        a.axhline(0, color="#555555", lw=0.8)
        a.set_xticks(np.arange(len(pols)))
        a.set_xticklabels(["Night\ncharging", "PV-surplus\nrule", "DRL (SAC)\nmean of 2 seeds", "Perfect\nforesight (DP)"])
        a.set_title(title, fontsize=11.5)
        a.grid(axis="x", visible=False)
    ax[0].set_ylabel("Saving vs no storage (AUD/week)")
    from matplotlib.patches import Patch
    ax[1].legend(handles=[Patch(color="#666666", alpha=1.0, label="export 0.036 AUD/kWh (base)"),
                          Patch(color="#666666", alpha=0.45, label="export 0.06 AUD/kWh")],
                 loc="upper left", frameon=False, fontsize=9.5)
    fig.tight_layout()
    fig.savefig(RES / "fig_kpis.png", dpi=150)
    plt.close(fig)


def training_fig():
    fig, a = plt.subplots(figsize=(8.5, 4.4))
    for s, ls in ((0, "-"), (1, "--")):
        info = json.loads((RES / f"train_info_seed{s}.json").read_text())
        v = np.array(info["validation"])
        a.plot(v[:, 0] / 1000, v[:, 1], ls, color=C["sac"], lw=1.8, marker="o", ms=3.5, label=f"DRL (SAC), seed {s}")
    bm = pd.read_csv(RES / "benchmarks.csv")
    val = bm[bm.week.str.startswith("val")].groupby("policy").saving_vs_idle_AUD.mean()
    for p in ("dp", "pv_rule"):
        a.axhline(val[p], color=C[p], lw=1.4, ls=":")
        a.text(101, val[p], LBL[p], va="center", fontsize=9.5, color=C[p])
    a.set_xlabel("Training steps (thousand hours of simulated operation)")
    a.set_ylabel("Validation saving vs no storage\n(AUD/week, mean of 2 weeks)")
    a.set_xlim(0, 100)
    a.legend(loc="lower right", frameon=False, fontsize=9.5)
    fig.tight_layout()
    fig.savefig(RES / "fig_training.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    week_fig()
    kpi_fig()
    if (RES / "benchmarks.csv").exists():
        training_fig()
    print("figures written to", RES)
