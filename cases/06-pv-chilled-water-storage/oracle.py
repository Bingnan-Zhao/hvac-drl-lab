"""Perfect-foresight benchmark for Case 06: dynamic programming on the tank state of charge.

1. The week is first simulated on the FMU with the tank idle. This gives, hour by hour, the cooling
   load, the grid power, the PV power and the outdoor temperature (they do not depend on the tank).
2. A quasi-steady model of the chillers gives the extra electric power when the chillers deliver the
   load plus a tank heat flow q: York YCAL curves of the Modelica model (P = Q EIRFunT(6 degC, TOut) / COP,
   linear part-load curve, so the result does not depend on the staging), with one calibration factor
   from the idle week of the FMU.
3. DP over the stored energy (10 kWh grid, moves of -60...+60 kW for one hour; discharge at most the
   cooling load, chillers at most their capacity at the outdoor temperature) minimises the electricity
   cost with the hourly net grid power, minus the value of the cold left at the end.
4. The DP policy table (move for every hour and state of charge) is then applied in closed loop to the
   FMU like any other policy, so its result is directly comparable with the rules and the agent.
"""
import numpy as np

import config
from rules import no_tank, rollout

DE = 10.0                     # kWh, grid of the stored energy
Q_MAX = 60.0                  # kW, tank heat flow at |yTan| = 1 (2.4 kg/s, about 6 K)
MOVES = np.arange(-6, 7)      # x DE per hour

# York YCAL0033EE (Buildings.Fluid.Chillers.Data.ElectricEIR), scaled to 2 x 60 kW
COP_NOM, PLR_MAX, Q_CHI = 3.1, 1.15, 60.0
CAP = [-0.2660645697, 0.0998714035, -0.0023814154, 0.0628316481, -0.0009644649, -0.0011249224]
EIR = [0.1807017787, 0.0271530312, -0.0004553574, 0.0188175079, 0.0002623276, -0.0012881189]
TEVA = 6.0


def biq(a, x, y):
    return a[0] + a[1] * x + a[2] * x * x + a[3] * y + a[4] * y * y + a[5] * x * y


def chiller_power(q_kW, tout, k_cal=1.0):
    return k_cal * np.maximum(q_kW, 0.0) * biq(EIR, TEVA, tout) / COP_NOM


def capacity(tout, n=2):
    return n * Q_CHI * PLR_MAX * biq(CAP, TEVA, tout)


def forecast(env):
    """Hourly arrays of the week with the tank idle (perfect forecast)."""
    df = rollout(env, no_tank)
    k_cal = df.PChi_kW.sum() / max(chiller_power(df.QChi_kW.to_numpy(), df.TOut.to_numpy()).sum(), 1e-9)
    return df, float(k_cal)


def hourly_costs(df, k_cal, price_export=config.PRICE_EXPORT):
    """Cost [AUD] of every hour for every move (inf if infeasible)."""
    q = np.maximum(df.QChi_kW.to_numpy(), 0.0)
    tout = df.TOut.to_numpy()
    pg = df.PGri_kW.to_numpy()
    p0 = chiller_power(q, tout, k_cal)
    C = np.full((len(df), len(MOVES)), np.inf)
    for j, m in enumerate(MOVES):
        qs = m * DE
        qc = q + qs
        ok = (qc >= -1e-6) & (qc <= capacity(tout) + 1e-6) & (abs(qs) <= Q_MAX + 1e-6)
        p = pg + chiller_power(qc, tout, k_cal) - p0
        c = np.where(p > 0, config.PRICE_IMPORT * p, price_export * p)
        C[ok, j] = c[ok]
    return C


def dp(C, e0=0.0, end_value=config.TANK_END_VALUE):
    hours = C.shape[0]
    ns = int(config.E_TAN_MAX // DE) + 1
    s0 = int(round(max(e0, 0.0) / DE))
    V = -end_value * DE * np.arange(ns)
    policy = np.zeros((hours, ns), dtype=int)
    s = np.arange(ns)
    for k in range(hours - 1, -1, -1):
        Vn = np.full(ns, np.inf)
        for j, m in enumerate(MOVES):
            if not np.isfinite(C[k, j]):
                continue
            sn = s + m
            ok = (sn >= 0) & (sn < ns)
            c = np.full(ns, np.inf)
            c[ok] = C[k, j] + V[sn[ok]]
            better = c < Vn
            Vn[better], policy[k, better] = c[better], j
        V = Vn
    return float(V[s0]), policy


class DPPolicy:
    """Closed-loop application of the DP table: the move for the current hour and the measured stored energy."""

    def __init__(self, policy, t0):
        self.policy, self.t0 = policy, t0

    def __call__(self, env, obs=None):
        k = int(round((env.plant.t - self.t0) / config.DT_CONTROL))
        k = min(max(k, 0), self.policy.shape[0] - 1)
        e = max(env.state["ETan"] / 3.6e6, 0.0)
        s = min(int(round(e / DE)), self.policy.shape[1] - 1)
        return float(np.clip(MOVES[self.policy[k, s]] * DE / Q_MAX, -1.0, 1.0))


def solve(env, price_export=config.PRICE_EXPORT):
    """Return (DPPolicy, idle-week DataFrame, calibration factor, DP cost estimate in AUD)."""
    df, k_cal = forecast(env)
    C = hourly_costs(df, k_cal, price_export)
    v, policy = dp(C)
    t0 = env.t_end - config.EPISODE_DAYS * 86400.0
    return DPPolicy(policy, t0), df, k_cal, v
