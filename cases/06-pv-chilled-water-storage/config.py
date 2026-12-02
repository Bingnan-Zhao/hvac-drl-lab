"""Case 06 configuration: air-cooled chillers, chilled water storage and rooftop PV (Brisbane office)."""
import sys
from pathlib import Path

CASE_DIR = Path(__file__).resolve().parent
REPO_DIR = CASE_DIR.parents[1]
sys.path.insert(0, str(REPO_DIR / "common"))

from hvacdrl.weather import Weather  # noqa: E402

RESULTS_DIR = CASE_DIR / "results"
MODELICA_DIR = REPO_DIR / "modelica" / "HVACDRL"
WEATHER_FILE = MODELICA_DIR / "Resources" / "weatherdata" / "AUS_QLD_Brisbane.Intl.AP.945780_TMYx.2011-2025.mos"
FMU_FILE = CASE_DIR / "fmu" / "Case06_System.fmu"

NZ = 5
ZONES = ["north", "south", "east", "west", "core"]
FMU_INPUTS = ["yTan"]
FMU_OUTPUTS = (["PLoa", "PPV", "PGri", "PHVAC", "PChi", "QChi", "QCoi", "TOut", "ETan", "TTanTop", "TTanBot",
                "TCHWSup", "mSec", "mPri", "nChiOn"]
               + [f"{n}[{i}]" for n in ("TZon", "phiZon") for i in range(1, NZ + 1)])

# Tariff (AUD/kWh). Import: AER default market offer 2026-27, Energex small business flat rate (incl. GST).
# Export: QCA, south-east Queensland 2024-25 average single-rate feed-in tariff for small business.
PRICE_IMPORT = 0.2894
PRICE_EXPORT = 0.036
PRICE_EXPORT_SENSITIVITY = 0.06   # QCA 2026-27 regulated feed-in tariff, regional Queensland

# Tank (Modelica: 40 m3, 6 degC supply, stored energy relative to 12 degC)
E_TAN_MAX = 40 * 995 * 4186 * 6 / 3.6e6   # kWh_th, about 278
COP_REF = 3.5                             # for the value of the cold left in the tank at the end of an episode
TANK_END_VALUE = PRICE_EXPORT / COP_REF   # AUD per kWh_th left in the tank (cold made from PV that would be exported)
SOC_FULL, SOC_EMPTY = 0.97, 0.03          # charging / discharging is ignored beyond these states of charge

# Occupancy (Modelica schedule: AHU on 06:00-18:00 on weekdays; people 07:00-18:00)
HOURS_ON = (6, 18)
HOURS_OCC = (8, 18)                       # comfort is evaluated 08:00-18:00 (after the morning pull-down)

DT_CONTROL = 3600.0
DT_COMM = 600.0                           # sub-step for energy, cost and outputs
# FMU numerics (see DESIGN_MEMO.md, "Numerical robustness"): new instance at every reset, communication
# steps of at most 10 s inside each sub-step, solver tolerance 1e-6.
FMU_COMM_STEP = 10.0
FMU_TOLERANCE = 1e-6
EPISODE_DAYS = 7                          # Sunday 00:00 to Sunday 00:00 (day 0 of the weather file is a Sunday)

# Comfort penalty while occupied (AUD-equivalent)
TZON_HIGH, TZON_LOW = 24.5, 20.5          # degC (zone set points 24 / 21 degC)
PHI_MAX = 0.65
TZON_WEIGHT = 1.0                         # AUD per K.h outside the band, summed over the zones
PHI_WEIGHT = 2.0                          # AUD per unit of RH.h above the limit, summed over the zones
COST_SCALE = 1.0                          # AUD per reward unit

# Weeks (start days are Sundays). Cooling season October-April.
TEST_START_DAYS = {"summer": 0, "autumn": 84}   # 1-7 January (hottest week), 26 March - 1 April
VAL_START_DAYS = [21, 301]                       # 22-28 January, 29 October - 4 November
_SEASON = list(range(273, 358, 7)) + list(range(0, 120, 7))
TRAIN_START_DAYS = [d for d in _SEASON if d not in list(TEST_START_DAYS.values()) + VAL_START_DAYS]


def load_weather() -> Weather:
    return Weather.from_mos(WEATHER_FILE)
