within HVACDRL.Case06;
model System
  "Office, air system and chilled water plant with Brisbane weather; inputs for the supervisory controller (chiller staging and primary flow)"
  package MediumA = Buildings.Media.Air "Moist air";
  package MediumW = Buildings.Media.Water "Water";
  parameter String weaFil=Modelica.Utilities.Files.loadResource(
    "modelica://HVACDRL/Resources/weatherdata/AUS_QLD_Brisbane.Intl.AP.945780_TMYx.2011-2025.mos")
    "Weather data file";
  parameter Integer nChi=2 "Number of chillers";
  parameter Modelica.Units.SI.Area APV=650 "Gross PV area (about 65 % of the roof)";
  parameter Real etaPV=0.20 "PV module efficiency";
  parameter Modelica.Units.SI.Angle tilPV=Modelica.Units.Conversions.from_deg(20) "PV tilt";
  final parameter Modelica.Units.SI.Power PPV_nominal=APV*0.9*etaPV*1000 "PV peak power (DC, 1000 W/m2)";

  parameter Modelica.Units.SI.MassFlowRate mTanMax=2.4
    "Tank flow at yTan = +1 or -1 (about 60 kW at 6 K, one chiller)";
  Modelica.Blocks.Interfaces.RealInput yTan(unit="1", min=-1, max=1)
    "Tank command: +1 charge at the maximum rate, 0 tank idle, -1 discharge at the maximum rate"
    annotation (Placement(transformation(extent={{-180,-55},{-140,-15}})));

  Buildings.BoundaryConditions.WeatherData.ReaderTMY3 weaDat(filNam=weaFil, computeWetBulbTemperature=false)
    "Weather data reader" annotation (Placement(transformation(extent={{-140,70},{-120,90}})));
  Schedules sch "Office schedules" annotation (Placement(transformation(extent={{-140,30},{-120,50}})));
  AirSystem air(vav(each reh(
    energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial, T_start=273.15 + 20)))
    "Air side: AHU, VAV boxes, zones. Reheat coils with a small heat capacity (time constant 30 s) instead of steady state:
     a steady-state coil fails when the reheat starts at almost zero air flow (AHU start on cold mornings)" annotation (Placement(transformation(extent={{-40,20},{0,60}})));
  Plant pla(nChi=nChi) "Chilled water plant" annotation (Placement(transformation(extent={{-40,-60},{0,-20}})));

  Buildings.Controls.OBC.CDL.Reals.LimitSlewRate onRam(raisingSlewRate=1/300, fallingSlewRate=-1/300, Td=10)
    "Soft start and stop of the AHU and the secondary pump: on signal ramped over 5 min"
    annotation (Placement(transformation(extent={{-112,56},{-104,64}})));
  Buildings.Controls.OBC.CDL.Reals.Limiter onLim(uMax=1, uMin=0)
    "Keeps the ramped on signal within 0...1 (the rate limiter can overshoot slightly below 0)"
    annotation (Placement(transformation(extent={{-100,56},{-92,64}})));

  // ---------------- Local plant control: primary flow and chiller staging ----------------
  Modelica.Blocks.Continuous.FirstOrder mSecFil(T=60, initType=Modelica.Blocks.Types.Init.InitialOutput, y_start=0)
    "Filtered secondary flow" annotation (Placement(transformation(extent={{-116,-110},{-106,-100}})));
  Modelica.Blocks.Sources.RealExpression mSecMea(y=pla.mSec) "Secondary flow"
    annotation (Placement(transformation(extent={{-140,-110},{-130,-100}})));
  Modelica.Blocks.Sources.RealExpression mPriSet(y=max(0, mSecFil.y + max(-1, min(1, yTan))*mTanMax))
    "Primary flow set point: load flow plus the tank command" annotation (Placement(transformation(extent={{-80,-48},{-60,-28}})));
  Modelica.Blocks.Logical.Hysteresis sta1(uLow=0.15*pla.mChi_nominal, uHigh=0.3*pla.mChi_nominal)
    "First chiller" annotation (Placement(transformation(extent={{-116,-80},{-106,-70}})));
  Modelica.Blocks.Logical.Hysteresis sta2(uLow=0.8*pla.mChi_nominal, uHigh=1.05*pla.mChi_nominal)
    "Second chiller when the flow exceeds one chiller" annotation (Placement(transformation(extent={{-116,-95},{-106,-85}})));
  Modelica.Blocks.Sources.RealExpression uChiSet[2](
    y={if sta1.y then 1 else 0, if sta1.y and sta2.y then 1 else 0}) "Chillers on"
    annotation (Placement(transformation(extent={{-80,-22},{-60,-2}})));

  // ---------------- Outputs for the supervisory controller ----------------
  Modelica.Blocks.Interfaces.RealOutput TOut(unit="K", displayUnit="degC") "Outdoor dry-bulb temperature"
    annotation (Placement(transformation(extent={{150,-10},{158,-2}})));
  Modelica.Blocks.Interfaces.RealOutput ETan(unit="J") "Cooling energy stored in the tank (relative to 12 degC)"
    annotation (Placement(transformation(extent={{150,-20},{158,-12}})));
  Modelica.Blocks.Interfaces.RealOutput TTanTop(unit="K", displayUnit="degC") "Tank top temperature"
    annotation (Placement(transformation(extent={{150,-30},{158,-22}})));
  Modelica.Blocks.Interfaces.RealOutput TTanBot(unit="K", displayUnit="degC") "Tank bottom temperature"
    annotation (Placement(transformation(extent={{150,-40},{158,-32}})));
  Modelica.Blocks.Interfaces.RealOutput TCHWSup(unit="K", displayUnit="degC") "Chilled water supply temperature to the AHU"
    annotation (Placement(transformation(extent={{150,-50},{158,-42}})));
  Modelica.Blocks.Interfaces.RealOutput mSec(unit="kg/s") "Secondary (load) chilled water flow"
    annotation (Placement(transformation(extent={{150,-60},{158,-52}})));
  Modelica.Blocks.Interfaces.RealOutput mPri(unit="kg/s") "Primary (chiller) chilled water flow"
    annotation (Placement(transformation(extent={{150,-70},{158,-62}})));
  Modelica.Blocks.Interfaces.RealOutput nChiOn(unit="1") "Number of running chillers"
    annotation (Placement(transformation(extent={{150,-80},{158,-72}})));
  Modelica.Blocks.Interfaces.RealOutput QChi(unit="W") "Cooling from the chillers"
    annotation (Placement(transformation(extent={{150,-90},{158,-82}})));
  Modelica.Blocks.Interfaces.RealOutput QCoi(unit="W") "Cooling load of the AHU coil"
    annotation (Placement(transformation(extent={{150,-100},{158,-92}})));
  Modelica.Blocks.Interfaces.RealOutput PChi(unit="W") "Electric power of the chillers"
    annotation (Placement(transformation(extent={{150,-110},{158,-102}})));
  Modelica.Blocks.Interfaces.RealOutput PHVAC(unit="W") "Electric power of chillers, pumps, fan and reheat"
    annotation (Placement(transformation(extent={{150,-120},{158,-112}})));
  Modelica.Blocks.Interfaces.RealOutput TZon[5](each unit="K", each displayUnit="degC") "Zone air temperatures"
    annotation (Placement(transformation(extent={{150,10},{158,18}})));
  Modelica.Blocks.Interfaces.RealOutput phiZon[5](each unit="1") "Zone relative humidity"
    annotation (Placement(transformation(extent={{150,0},{158,8}})));
  Modelica.Blocks.Sources.RealExpression outExp[20](y=cat(1,
    {weaDat.weaBus.TDryBul, pla.ETan, pla.TTan[1], pla.TTan[pla.nSeg], pla.TSup, pla.mSec, pla.mPri,
     sum(uChiSet.y), pla.QChi, air.QCoi, pla.PChi, pla.PChi + pla.PPum + air.PFan + air.PReh}, {0, 0, 0, 0, 0, 0, 0, 0}))
    "Scalar outputs (last 8 entries unused)" annotation (Placement(transformation(extent={{100,-70},{120,-50}})));

  // ---------------- Electricity: rooftop PV, building load, grid ----------------
  Buildings.Electrical.AC.OnePhase.Sources.PVSimpleOriented pv(
    A=APV, fAct=0.9, eta=etaPV, eta_DCAC=0.96, pf=1, til=tilPV, azi=Buildings.Types.Azimuth.N, V_nominal=230)
    "Rooftop PV, facing north" annotation (Placement(transformation(extent={{60,60},{80,80}})));
  Buildings.Electrical.AC.OnePhase.Loads.Resistive loa(mode=Buildings.Electrical.Types.Load.VariableZ_P_input, V_nominal=230)
    "All electric loads of the building" annotation (Placement(transformation(extent={{60,20},{80,40}})));
  Buildings.Electrical.AC.OnePhase.Sources.Grid gri(f=50, V=230) "Grid connection"
    annotation (Placement(transformation(extent={{96,86},{116,106}})));
  Modelica.Blocks.Sources.RealExpression PLoaExp(
    y=pla.PChi + pla.PPum + air.PFan + air.PReh + air.PBui) "Electric load (positive)"
    annotation (Placement(transformation(extent={{120,20},{100,40}})));
  Modelica.Blocks.Math.Gain neg(k=-1) "Load power is negative in the electrical library"
    annotation (Placement(transformation(extent={{94,26},{86,34}})));
  Modelica.Blocks.Interfaces.RealOutput PLoa(unit="W") "Electric power of the building (HVAC, lighting, equipment)"
    annotation (Placement(transformation(extent={{150,72},{158,80}})));
  Modelica.Blocks.Interfaces.RealOutput PPV(unit="W") "AC power of the PV"
    annotation (Placement(transformation(extent={{150,96},{158,104}})));
  Modelica.Blocks.Interfaces.RealOutput PGri(unit="W") "Power from the grid (positive: import, negative: export)"
    annotation (Placement(transformation(extent={{150,84},{158,92}})));
  Modelica.Blocks.Sources.RealExpression PGriExp(y=PLoaExp.y - pv.P) "Net grid power"
    annotation (Placement(transformation(extent={{118,84},{134,92}})));
equation
  connect(onRam.y, onLim.u) annotation (Line(points={{-103.2,60},{-100.8,60}}, color={0,0,127}));
  connect(sch.on, onRam.u) annotation (Line(points={{-119,46},{-116,46},{-116,60},{-112.8,60}}, color={0,0,127}));
  connect(weaDat.weaBus, air.weaBus) annotation (Line(points={{-120,80},{-40,80},{-40,60}}, color={255,204,51}, thickness=0.5));
  connect(weaDat.weaBus, pla.weaBus) annotation (Line(points={{-120,80},{-116,80},{-116,100},{-156,100},{-156,6},{-40,6},{-40,-20}}, color={255,204,51}, thickness=0.5));
  connect(onLim.y, air.on) annotation (Line(points={{-91.2,60},{-52,60},{-52,52},{-44,52}}, color={0,0,127}));
  connect(sch.occ, air.occ) annotation (Line(points={{-119,42},{-56,42},{-56,44},{-44,44}}, color={0,0,127}));
  connect(sch.lig, air.lig) annotation (Line(points={{-119,38},{-56,38},{-56,36},{-44,36}}, color={0,0,127}));
  connect(sch.equ, air.equ) annotation (Line(points={{-119,34},{-52,34},{-52,28},{-44,28}}, color={0,0,127}));
  connect(onLim.y, pla.uSec) annotation (Line(points={{-91.2,60},{-86,60},{-86,-52},{-44,-52}}, color={0,0,127}));
  connect(pla.port_b, air.port_a) annotation (Line(points={{0,-28},{10,-28},{10,0},{-32,0},{-32,20}}, color={0,127,255}));
  connect(air.port_b, pla.port_a) annotation (Line(points={{-8,20},{-8,10},{18,10},{18,-52},{0,-52}}, color={0,127,255}));
  connect(mSecMea.y, mSecFil.u) annotation (Line(points={{-129.5,-105},{-117,-105}}, color={0,0,127}));
  connect(mPriSet.y, pla.mPriSet) annotation (Line(points={{-59,-38},{-50,-38},{-50,-40},{-44,-40}}, color={0,0,127}));
  connect(mPriSet.y, sta1.u) annotation (Line(points={{-59,-38},{-56,-38},{-56,-62},{-122,-62},{-122,-75},{-117,-75}}, color={0,0,127}));
  connect(mPriSet.y, sta2.u) annotation (Line(points={{-59,-38},{-56,-38},{-56,-62},{-122,-62},{-122,-90},{-117,-90}}, color={0,0,127}));
  connect(uChiSet.y, pla.uChi) annotation (Line(points={{-59,-12},{-52,-12},{-52,-28},{-44,-28}}, color={0,0,127}));
  connect(outExp[1].y, TOut) annotation (Line(points={{121,-60},{136,-60},{136,-6},{150,-6}}, color={0,0,127}));
  connect(outExp[2].y, ETan) annotation (Line(points={{121,-60},{136,-60},{136,-16},{150,-16}}, color={0,0,127}));
  connect(outExp[3].y, TTanTop) annotation (Line(points={{121,-60},{136,-60},{136,-26},{150,-26}}, color={0,0,127}));
  connect(outExp[4].y, TTanBot) annotation (Line(points={{121,-60},{136,-60},{136,-36},{150,-36}}, color={0,0,127}));
  connect(outExp[5].y, TCHWSup) annotation (Line(points={{121,-60},{136,-60},{136,-46},{150,-46}}, color={0,0,127}));
  connect(outExp[6].y, mSec) annotation (Line(points={{121,-60},{136,-60},{136,-56},{150,-56}}, color={0,0,127}));
  connect(outExp[7].y, mPri) annotation (Line(points={{121,-60},{136,-60},{136,-66},{150,-66}}, color={0,0,127}));
  connect(outExp[8].y, nChiOn) annotation (Line(points={{121,-60},{136,-60},{136,-76},{150,-76}}, color={0,0,127}));
  connect(outExp[9].y, QChi) annotation (Line(points={{121,-60},{136,-60},{136,-86},{150,-86}}, color={0,0,127}));
  connect(outExp[10].y, QCoi) annotation (Line(points={{121,-60},{136,-60},{136,-96},{150,-96}}, color={0,0,127}));
  connect(outExp[11].y, PChi) annotation (Line(points={{121,-60},{136,-60},{136,-106},{150,-106}}, color={0,0,127}));
  connect(outExp[12].y, PHVAC) annotation (Line(points={{121,-60},{136,-60},{136,-116},{150,-116}}, color={0,0,127}));
  connect(air.TZon, TZon) annotation (Line(points={{1.4,34},{30,34},{30,14},{150,14}}, color={0,0,127}));
  connect(air.phiZon, phiZon) annotation (Line(points={{1.4,30},{26,30},{26,4},{150,4}}, color={0,0,127}));
  connect(weaDat.weaBus, pv.weaBus) annotation (Line(points={{-120,80},{70,80},{70,79}}, color={255,204,51}, thickness=0.5));
  connect(pv.terminal, gri.terminal) annotation (Line(points={{60,70},{54,70},{54,52},{106,52},{106,86}}, color={0,120,120}));
  connect(loa.terminal, gri.terminal) annotation (Line(points={{60,30},{54,30},{54,52},{106,52},{106,86}}, color={0,120,120}));
  connect(PLoaExp.y, neg.u) annotation (Line(points={{99,30},{94.8,30}}, color={0,0,127}));
  connect(neg.y, loa.Pow) annotation (Line(points={{85.6,30},{82,30}}, color={0,0,127}));
  connect(PLoaExp.y, PLoa) annotation (Line(points={{99,30},{98,30},{98,44},{144,44},{144,76},{150,76}}, color={0,0,127}));
  connect(pv.P, PPV) annotation (Line(points={{81,77},{86,77},{86,112},{140,112},{140,100},{150,100}}, color={0,0,127}));
  connect(PGriExp.y, PGri) annotation (Line(points={{134.8,88},{150,88}}, color={0,0,127}));
  annotation (
    Diagram(coordinateSystem(extent={{-180,-125},{170,120}}), graphics={
      Text(extent={{-180,-6},{-140,-12}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="yTan is used in mPriSet"),
      Text(extent={{-104,-104},{-60,-110}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="mSecFil.y is used in mPriSet"),
      Text(extent={{-104,-74},{-60,-80}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="sta1.y, sta2.y are used in uChiSet"),
      Text(extent={{-140,-114},{0,-122}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="Local plant control: chillers staged on the primary flow; primary flow = filtered load flow + yTan x mTanMax"),
      Text(extent={{58,118},{100,112}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="Rooftop PV, building load, grid"),
      Text(extent={{94,-64},{132,-72}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="outputs to the controller")}),
    Icon(graphics={
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,140},{150,105}}, textColor={0,0,255}, textString="%name"),
      Text(extent={{-80,40},{80,-40}}, textColor={0,0,127}, textString="Case 06")}),
    Documentation(info="<html>
<p>Coupled model of Case&nbsp;06 (about 117 kWp rooftop PV, flat tariff evaluated in Python).
The supervisory controller (rule or DRL agent, through the FMU) sets one input, <code>yTan</code>:
the primary (chiller) flow is the measured load flow plus <code>yTan</code> times <code>mTanMax</code>,
so the tank is charged (+) or discharged (-) at that rate; the chillers are staged on the primary flow.</p>
</html>"));
end System;
