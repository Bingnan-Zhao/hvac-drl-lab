within HVACDRL.Case06;
model AirSystem
  "Air handling unit with a chilled water coil and five VAV boxes serving the five zones of a two-storey office (G36 supply air reset)"
  replaceable package MediumA = Buildings.Media.Air "Moist air";
  replaceable package MediumW = Buildings.Media.Water "Water";

  parameter Integer nZon=5 "Number of zones";
  // ---------------- Building (40 m x 25 m, two storeys, 4.5 m perimeter depth) ----------------
  parameter Modelica.Units.SI.Area AFlo[nZon]={360, 360, 144, 144, 992}
    "Floor areas (north, south, east, west, core), both storeys";
  parameter Modelica.Units.SI.Length lFac[nZon]={40, 40, 16, 16, 0} "Facade length per storey";
  parameter Real winWalRat=0.4 "Window to wall ratio";
  parameter Modelica.Units.SI.Length depOveNor=1.0 "Depth of the overhang above the north windows";
  // ---------------- VAV boxes ----------------
  parameter Modelica.Units.SI.MassFlowRate mBox_nominal[nZon]={1.6, 1.4, 1.1, 1.0, 2.2}
    "Design air flow of the VAV boxes (1.3 x the peak flow of the hottest week, ideal chilled water run)";
  parameter Real yBoxMin=0.3 "Minimum air flow fraction of the VAV boxes";
  parameter Modelica.Units.SI.HeatFlowRate QReh_nominal[nZon]={8E3, 8E3, 4E3, 4E3, 6E3} "Electric reheat capacity";
  parameter Modelica.Units.SI.Temperature TZonCooSet=273.15 + 24 "Zone cooling set point";
  parameter Modelica.Units.SI.Temperature TZonHeaSet=273.15 + 21 "Zone heating set point";
  // ---------------- AHU ----------------
  parameter Modelica.Units.SI.MassFlowRate mAir_nominal=7.5 "Design AHU air flow";
  parameter Modelica.Units.SI.PressureDifference dpFan_nominal=700 "Fan pressure rise at design flow";
  parameter Modelica.Units.SI.PressureDifference dpFanMin=200 "Fan pressure rise at zero flow demand";
  parameter Modelica.Units.SI.MassFlowRate mOA_nominal=2.3 "Outdoor air flow (200 people, 10 L/s each)";
  parameter Modelica.Units.SI.HeatFlowRate QCoi_nominal=150E3 "Design total coil load";
  parameter Modelica.Units.SI.MassFlowRate mCHW_nominal=6.0 "Design chilled water flow (6/12 degC)";
  parameter Modelica.Units.SI.Temperature TCHW_nominal=273.15 + 6 "Design chilled water supply temperature";
  parameter Modelica.Units.SI.PressureDifference dpCoi_nominal=40E3 "Water side pressure drop of the coil";
  parameter Modelica.Units.SI.PressureDifference dpVal_nominal=30E3 "Pressure drop of the coil valve, fully open";
  // ---------------- Supply air temperature reset (ASHRAE G36 5.16.2) ----------------
  parameter Modelica.Units.SI.Temperature TSupMin=273.15 + 12.5 "Lowest supply air temperature set point";
  parameter Modelica.Units.SI.Temperature TSupMax=273.15 + 18 "Highest supply air temperature set point";
  parameter Modelica.Units.SI.Temperature OATMin=273.15 + 16 "Below this outdoor temperature, T is fully used";
  parameter Modelica.Units.SI.Temperature OATMax=273.15 + 21 "Above this outdoor temperature, TSupMin is used";

  // ---------------- Connectors ----------------
  Buildings.BoundaryConditions.WeatherData.Bus weaBus "Weather data"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-300,205}),
      iconTransformation(extent={{-110,90},{-90,110}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = MediumW) "Chilled water supply"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={0,230}),
      iconTransformation(extent={{-70,-110},{-50,-90}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = MediumW) "Chilled water return"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-120,230}),
      iconTransformation(extent={{50,-110},{70,-90}})));
  Modelica.Blocks.Interfaces.RealInput on(unit="1") "AHU on (1) or off (0)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-310,-18}), iconTransformation(extent={{-140,40},{-100,80}})));
  Modelica.Blocks.Interfaces.RealInput occ(unit="1") "Occupancy fraction"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-310,-30}), iconTransformation(extent={{-140,0},{-100,40}})));
  Modelica.Blocks.Interfaces.RealInput lig(unit="1") "Lighting use fraction"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-310,-42}), iconTransformation(extent={{-140,-40},{-100,0}})));
  Modelica.Blocks.Interfaces.RealInput equ(unit="1") "Equipment use fraction"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-310,-54}), iconTransformation(extent={{-140,-80},{-100,-40}})));
  Modelica.Blocks.Interfaces.RealOutput QCoi(unit="W") "Coil heat flow into the chilled water"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,120}), iconTransformation(extent={{100,83},{114,97}})));
  Modelica.Blocks.Interfaces.RealOutput PFan(unit="W") "Supply fan power"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,98}), iconTransformation(extent={{100,63},{114,77}})));
  Modelica.Blocks.Interfaces.RealOutput PReh(unit="W") "Electric reheat power of the VAV boxes"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,76}), iconTransformation(extent={{100,43},{114,57}})));
  Modelica.Blocks.Interfaces.RealOutput PBui(unit="W") "Lighting and equipment power"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,54}), iconTransformation(extent={{100,23},{114,37}})));
  Modelica.Blocks.Interfaces.RealOutput TSup(unit="K", displayUnit="degC") "Supply air temperature"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,32}), iconTransformation(extent={{100,3},{114,17}})));
  Modelica.Blocks.Interfaces.RealOutput TSupSet(unit="K", displayUnit="degC") "Supply air temperature set point"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,10}), iconTransformation(extent={{100,-17},{114,-3}})));
  Modelica.Blocks.Interfaces.RealOutput TZon[nZon](each unit="K", each displayUnit="degC")
    "Zone air temperatures (north, south, east, west, core)"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,-12}), iconTransformation(extent={{100,-37},{114,-23}})));
  Modelica.Blocks.Interfaces.RealOutput phiZon[nZon](each unit="1") "Zone relative humidity"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,-34}), iconTransformation(extent={{100,-57},{114,-43}})));
  Modelica.Blocks.Interfaces.RealOutput yCoo[nZon](each unit="1") "Cooling loop signals of the VAV boxes"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,-56}), iconTransformation(extent={{100,-77},{114,-63}})));
  Modelica.Blocks.Interfaces.RealOutput yVal(unit="1") "Coil valve position"
    annotation (Placement(transformation(extent={{-6,-6},{6,6}}, origin={465,-78}), iconTransformation(extent={{100,-97},{114,-83}})));

  // ---------------- AHU ----------------
  Buildings.Fluid.Sources.Outside amb(redeclare package Medium = MediumA, nPorts=1) "Relief air to outdoors"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-250,150})));
  Buildings.Fluid.Sources.MassFlowSource_WeatherData souOA(
    redeclare package Medium = MediumA, use_m_flow_in=true, nPorts=1) "Outdoor air intake (minimum outdoor air)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-250,110})));
  Modelica.Blocks.Sources.RealExpression mOASet(y=on*mOA_nominal) "Outdoor air flow while the AHU runs"
    annotation (Placement(transformation(extent={{12,-4},{-12,4}}, origin={-232,130})));
  Buildings.Fluid.FixedResistances.PressureDrop resRel(
    redeclare package Medium = MediumA, m_flow_nominal=mOA_nominal, dp_nominal=20, linearized=true)
    "Relief damper and louvre"
    annotation (Placement(transformation(extent={{10,-10},{-10,10}}, origin={-215,150})));
  Buildings.Fluid.MixingVolumes.MixingVolume volMix(
    redeclare package Medium = MediumA, V=30, m_flow_nominal=mAir_nominal, nPorts=8,
    energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial, massDynamics=Modelica.Fluid.Types.Dynamics.SteadyState,
    T_start=273.15 + 24)
    "Mixing plenum: relief, outdoor air, return air of the five zones, supply fan inlet"
    annotation (Placement(transformation(extent={{-15,-15},{15,15}}, origin={-180,170})));
  Buildings.Fluid.Movers.Preconfigured.FlowControlled_dp fanSup(
    redeclare package Medium = MediumA, m_flow_nominal=mAir_nominal, dp_nominal=dpFan_nominal,
    energyDynamics=Modelica.Fluid.Types.Dynamics.DynamicFreeInitial)
    "Supply fan (pressure rise follows the flow demand of the boxes)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-150,140})));
  Modelica.Blocks.Sources.RealExpression dpFanSet(y=on*(dpFanMin + (dpFan_nominal - dpFanMin)*yAirSet.y^2))
    "Fan pressure set point"
    annotation (Placement(transformation(extent={{15,-5},{-15,5}}, origin={-120,170})));
  Modelica.Blocks.Sources.RealExpression yAirSet(
    y=sum(vav[i].dam.y*mBox_nominal[i] for i in 1:nZon)/mAir_nominal)
    "AHU air flow demand (sum of the box set points)"
    annotation (Placement(transformation(extent={{-20,-5},{20,5}}, origin={-200,198})));
  Buildings.Fluid.HeatExchangers.WetCoilEffectivenessNTU cor(
    redeclare package Medium1 = MediumW, redeclare package Medium2 = MediumA,
    m1_flow_nominal=mCHW_nominal, m2_flow_nominal=mAir_nominal, dp1_nominal=dpCoi_nominal, dp2_nominal=200,
    use_Q_flow_nominal=true, Q_flow_nominal=-QCoi_nominal,
    T_a1_nominal=TCHW_nominal, T_a2_nominal=273.15 + 27, w_a2_nominal=0.0125)
    "AHU cooling coil (wet, effectiveness-NTU)"
    annotation (Placement(transformation(extent={{20,-20},{-20,20}}, origin={-70,152})));
  Buildings.Fluid.Actuators.Valves.TwoWayEqualPercentage valCoi(
    redeclare package Medium = MediumW, m_flow_nominal=mCHW_nominal, dpValve_nominal=dpVal_nominal,
    use_strokeTime=false, l=0.002)
    "Coil control valve"
    annotation (Placement(transformation(extent={{10,-10},{-10,10}}, origin={-25,190})));
  Buildings.Fluid.Sensors.TemperatureTwoPort senTSup(
    redeclare package Medium = MediumA, m_flow_nominal=mAir_nominal, T_start=273.15 + 13)
    "Supply air temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-25,140})));

  // ---------------- VAV boxes and zones ----------------
  HVACDRL.Case05.VAVBox vav[nZon](
    redeclare each package Medium = MediumA, m_flow_nominal=mBox_nominal, each yMin=yBoxMin,
    QReh_nominal=QReh_nominal, each TCooSet=TZonCooSet, each THeaSet=TZonHeaSet)
    "VAV boxes (north, south, east, west, core)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={140,100})));
  Zone zonPer[4](
    redeclare each package Medium = MediumA, AFlo=AFlo[1:4], each haveWin=true,
    azi={Buildings.Types.Azimuth.N, Buildings.Types.Azimuth.S, Buildings.Types.Azimuth.E, Buildings.Types.Azimuth.W},
    lFac=lFac[1:4], each winWalRat=winWalRat, depOve={depOveNor, 0, 0, 0},
    m_flow_nominal=mBox_nominal[1:4], each T_start=TZonCooSet)
    "Perimeter zones (north, south, east, west; both storeys merged per orientation)"
    annotation (Placement(transformation(extent={{-20,-20},{20,20}}, origin={140,40})));
  Zone zonCor(
    redeclare package Medium = MediumA, AFlo=AFlo[5], haveWin=false, lFac=0,
    m_flow_nominal=mBox_nominal[5], T_start=TZonCooSet)
    "Core zone (both storeys, no exterior walls)"
    annotation (Placement(transformation(extent={{-20,-20},{20,20}}, origin={340,40})));

  // ---------------- Supply air temperature set point and control ----------------
  Modelica.Blocks.Routing.RealPassThrough TOutPas "Outdoor dry-bulb temperature"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-262,-100})));
  Buildings.Controls.OBC.CDL.Reals.GreaterThreshold onBoo(t=0.5) "AHU on"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-250,-40})));
  Modelica.Blocks.Sources.RealExpression reqExp(
    y=sum((if vav[i].yCoo > 0.95 then 1 else 0) for i in 1:nZon))
    "Cooling SAT requests: one per zone whose cooling loop exceeds 95 %"
    annotation (Placement(transformation(extent={{-10,-5},{10,5}}, origin={-266,-70})));
  Buildings.Controls.OBC.CDL.Conversions.RealToInteger reqInt "Number of requests"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-235,-70})));
  Buildings.Controls.OBC.ASHRAE.G36.Generic.TrimAndRespond triRes(
    iniSet=TSupMax, minSet=TSupMin, maxSet=TSupMax, delTim=600, samplePeriod=120,
    numIgnReq=1, triAmo=0.1, resAmo=-0.2, maxRes=-0.6)
    "G36 trim and respond of T (5.16.2.2): +0.1 K trim, -0.2 K per request, every 2 min"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-205,-48})));
  Buildings.Controls.OBC.CDL.Reals.Sources.Constant OATMinCon(k=OATMin) "Outdoor temperature below which T is used"
    annotation (Placement(transformation(extent={{-7,-7},{7,7}}, origin={-185,-30})));
  Buildings.Controls.OBC.CDL.Reals.Sources.Constant OATMaxCon(k=OATMax) "Outdoor temperature above which TSupMin is used"
    annotation (Placement(transformation(extent={{-7,-7},{7,7}}, origin={-195,-112})));
  Buildings.Controls.OBC.CDL.Reals.Sources.Constant TSupMinCon(k=TSupMin) "Lowest supply air set point"
    annotation (Placement(transformation(extent={{-7,-7},{7,7}}, origin={-195,-128})));
  Buildings.Controls.OBC.CDL.Reals.Line oatRes(limitBelow=true, limitAbove=true)
    "G36 supply air set point: T at low and TSupMin at high outdoor temperature"
    annotation (Placement(transformation(extent={{-15,-15},{15,15}}, origin={-150,-70})));
  Buildings.Controls.OBC.CDL.Reals.PID conSup(
    controllerType=Buildings.Controls.OBC.CDL.Types.SimpleController.PI,
    k=0.2, Ti=120, reverseActing=false) "Supply air temperature -> coil valve"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-60,-70})));
  Modelica.Blocks.Sources.RealExpression TSupMea(y=senTSup.T) "Measured supply air temperature"
    annotation (Placement(transformation(extent={{-15,-5},{15,5}}, origin={-90,-100})));
  Modelica.Blocks.Sources.RealExpression yValSet(y=on*conSup.y) "Valve closed while the AHU is off"
    annotation (Placement(transformation(extent={{15,-5},{-15,5}}, origin={15,206})));

  // ---------------- Outputs ----------------
  Modelica.Blocks.Sources.RealExpression QCoiExp(y=cor.Q1_flow)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,120})));
  Modelica.Blocks.Sources.RealExpression PFanExp(y=fanSup.P)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,98})));
  Modelica.Blocks.Sources.RealExpression PRehExp(y=sum(vav.QReh))
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,76})));
  Modelica.Blocks.Sources.RealExpression PBuiExp(y=sum(zonPer.PEle) + zonCor.PEle)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,54})));
  Modelica.Blocks.Sources.RealExpression TSupExp(y=senTSup.T)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,32})));
  Modelica.Blocks.Sources.RealExpression TSupSetExp(y=oatRes.y)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,10})));
  Modelica.Blocks.Sources.RealExpression TZonExp[nZon](y=cat(1, zonPer.TZon, {zonCor.TZon}))
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,-12})));
  Modelica.Blocks.Sources.RealExpression phiZonExp[nZon](y=cat(1, zonPer.phi, {zonCor.phi}))
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,-34})));
  Modelica.Blocks.Sources.RealExpression yCooExp[nZon](y=vav.yCoo)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,-56})));
  Modelica.Blocks.Sources.RealExpression yValExp(y=valCoi.y_actual)
    annotation (Placement(transformation(extent={{-18,-5},{18,5}}, origin={428,-78})));

equation
  connect(weaBus, amb.weaBus)
    annotation (Line(points={{-300,205},{-280,205},{-280,150.2},{-260,150.2}}, color={255,204,51}, thickness=0.5));
  connect(weaBus, souOA.weaBus)
    annotation (Line(points={{-300,205},{-280,205},{-280,110.2},{-260,110.2}}, color={255,204,51}, thickness=0.5));
  connect(weaBus.TDryBul, TOutPas.u)
    annotation (Line(points={{-300,205},{-280,205},{-280,-100},{-271.6,-100}}, color={255,204,51}, thickness=0.5));
  for i in 1:nZon loop
    connect(senTSup.port_b, vav[i].port_a)
      annotation (Line(points={{-15,140},{140,140},{140,110}}, color={0,127,255}));
    connect(on, vav[i].on)
      annotation (Line(points={{-310,-18},{112,-18},{112,106},{128,106}}, color={0,0,127}));
  end for;
  for i in 1:4 loop
    connect(weaBus, zonPer[i].weaBus)
      annotation (Line(points={{-300,205},{-280,205},{-280,218},{152,218},{152,60}}, color={255,204,51}, thickness=0.5));
    connect(vav[i].port_b, zonPer[i].port_a)
      annotation (Line(points={{140,90},{140,60}}, color={0,127,255}));
    connect(zonPer[i].port_b, volMix.ports[2 + i])
      annotation (Line(points={{140,20},{140,8},{-180,8},{-180,155}}, color={0,127,255}));
    connect(zonPer[i].TZon, vav[i].TZon)
      annotation (Line(points={{162,48},{168,48},{168,80},{146,80},{146,88}}, color={0,0,127}));
    connect(occ, zonPer[i].occ)
      annotation (Line(points={{-310,-30},{100,-30},{100,54},{116,54}}, color={0,0,127}));
    connect(lig, zonPer[i].lig)
      annotation (Line(points={{-310,-42},{104,-42},{104,44},{116,44}}, color={0,0,127}));
    connect(equ, zonPer[i].equ)
      annotation (Line(points={{-310,-54},{108,-54},{108,34},{116,34}}, color={0,0,127}));
  end for;
  connect(weaBus, zonCor.weaBus)
    annotation (Line(points={{-300,205},{-280,205},{-280,218},{352,218},{352,60}}, color={255,204,51}, thickness=0.5));
  connect(vav[5].port_b, zonCor.port_a)
    annotation (Line(points={{140,90},{140,76},{340,76},{340,60}}, color={0,127,255}));
  connect(zonCor.port_b, volMix.ports[7])
    annotation (Line(points={{340,20},{340,2},{-178,2},{-178,155}}, color={0,127,255}));
  connect(zonCor.TZon, vav[5].TZon)
    annotation (Line(points={{362,48},{370,48},{370,84},{146,84},{146,88}}, color={0,0,127}));
  connect(occ, zonCor.occ)
    annotation (Line(points={{-310,-30},{300,-30},{300,54},{316,54}}, color={0,0,127}));
  connect(lig, zonCor.lig)
    annotation (Line(points={{-310,-42},{304,-42},{304,44},{316,44}}, color={0,0,127}));
  connect(equ, zonCor.equ)
    annotation (Line(points={{-310,-54},{308,-54},{308,34},{316,34}}, color={0,0,127}));
  connect(mOASet.y, souOA.m_flow_in)
    annotation (Line(points={{-245.2,130},{-266,130},{-266,118},{-260,118}}, color={0,0,127}));
  connect(volMix.ports[1], resRel.port_a)
    annotation (Line(points={{-185,155},{-185,150},{-205,150}}, color={0,127,255}));
  connect(resRel.port_b, amb.ports[1])
    annotation (Line(points={{-225,150},{-240,150}}, color={0,127,255}));
  connect(souOA.ports[1], volMix.ports[2])
    annotation (Line(points={{-240,110},{-183,110},{-183,155}}, color={0,127,255}));
  connect(volMix.ports[8], fanSup.port_a)
    annotation (Line(points={{-175,155},{-175,140},{-160,140}}, color={0,127,255}));
  connect(dpFanSet.y, fanSup.dp_in)
    annotation (Line(points={{-136.5,170},{-150,170},{-150,152}}, color={0,0,127}));
  connect(fanSup.port_b, cor.port_a2)
    annotation (Line(points={{-140,140},{-90,140}}, color={0,127,255}));
  connect(cor.port_b2, senTSup.port_a)
    annotation (Line(points={{-50,140},{-35,140}}, color={0,127,255}));
  connect(port_a, valCoi.port_a)
    annotation (Line(points={{0,230},{0,190},{-15,190}}, color={0,127,255}));
  connect(valCoi.port_b, cor.port_a1)
    annotation (Line(points={{-35,190},{-42,190},{-42,164},{-50,164}}, color={0,127,255}));
  connect(cor.port_b1, port_b)
    annotation (Line(points={{-90,164},{-120,164},{-120,230}}, color={0,127,255}));
  connect(yValSet.y, valCoi.y)
    annotation (Line(points={{-1.5,206},{-25,206},{-25,202}}, color={0,0,127}));
  connect(on, onBoo.u)
    annotation (Line(points={{-310,-18},{-270,-18},{-270,-40},{-259.6,-40}}, color={0,0,127}));
  connect(onBoo.y, triRes.uDevSta)
    annotation (Line(points={{-240.4,-40},{-217,-40}}, color={255,0,255}));
  connect(reqExp.y, reqInt.u)
    annotation (Line(points={{-255,-70},{-244.6,-70}}, color={0,0,127}));
  connect(reqInt.y, triRes.numOfReq)
    annotation (Line(points={{-225.4,-70},{-221,-70},{-221,-56},{-217,-56}}, color={255,127,0}));
  connect(OATMinCon.y, oatRes.x1)
    annotation (Line(points={{-176.6,-30},{-172,-30},{-172,-58},{-168,-58}}, color={0,0,127}));
  connect(triRes.y, oatRes.f1)
    annotation (Line(points={{-193,-48},{-176,-48},{-176,-64},{-168,-64}}, color={0,0,127}));
  connect(TOutPas.y, oatRes.u)
    annotation (Line(points={{-253.2,-100},{-180,-100},{-180,-70},{-168,-70}}, color={0,0,127}));
  connect(OATMaxCon.y, oatRes.x2)
    annotation (Line(points={{-186.6,-112},{-176,-112},{-176,-76},{-168,-76}}, color={0,0,127}));
  connect(TSupMinCon.y, oatRes.f2)
    annotation (Line(points={{-186.6,-128},{-172,-128},{-172,-82},{-168,-82}}, color={0,0,127}));
  connect(oatRes.y, conSup.u_s)
    annotation (Line(points={{-132,-70},{-72,-70}}, color={0,0,127}));
  connect(TSupMea.y, conSup.u_m)
    annotation (Line(points={{-73.5,-100},{-60,-100},{-60,-82}}, color={0,0,127}));
  connect(QCoiExp.y, QCoi) annotation (Line(points={{447.8,120},{465,120}}, color={0,0,127}));
  connect(PFanExp.y, PFan) annotation (Line(points={{447.8,98},{465,98}}, color={0,0,127}));
  connect(PRehExp.y, PReh) annotation (Line(points={{447.8,76},{465,76}}, color={0,0,127}));
  connect(PBuiExp.y, PBui) annotation (Line(points={{447.8,54},{465,54}}, color={0,0,127}));
  connect(TSupExp.y, TSup) annotation (Line(points={{447.8,32},{465,32}}, color={0,0,127}));
  connect(TSupSetExp.y, TSupSet) annotation (Line(points={{447.8,10},{465,10}}, color={0,0,127}));
  connect(TZonExp.y, TZon) annotation (Line(points={{447.8,-12},{465,-12}}, color={0,0,127}));
  connect(phiZonExp.y, phiZon) annotation (Line(points={{447.8,-34},{465,-34}}, color={0,0,127}));
  connect(yCooExp.y, yCoo) annotation (Line(points={{447.8,-56},{465,-56}}, color={0,0,127}));
  connect(yValExp.y, yVal) annotation (Line(points={{447.8,-78},{465,-78}}, color={0,0,127}));
  annotation (
    Diagram(coordinateSystem(extent={{-320,-200},{480,240}}), graphics={
      Text(extent={{-260,232},{-120,224}}, textColor={95,95,95}, horizontalAlignment=TextAlignment.Left,
        textString="AHU: outdoor air, relief, mixing plenum, supply fan, wet coil with control valve"),
      Text(extent={{156,128},{300,120}}, textColor={95,95,95}, horizontalAlignment=TextAlignment.Left,
        textString="VAV boxes [5] (Case05.VAVBox)"),
      Text(extent={{170,-6},{420,-14}}, textColor={95,95,95}, horizontalAlignment=TextAlignment.Left,
        textString="Zones [5] (MixedAir): north, south, east, west, core")}),
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}), graphics={
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,140},{150,105}}, textColor={0,0,255}, textString="%name"),
      Text(extent={{-96,67},{-30,53}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="on"),
      Text(extent={{-96,27},{-30,13}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="occ"),
      Text(extent={{-96,-13},{-30,-27}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="lig"),
      Text(extent={{-96,-53},{-30,-67}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="equ"),
      Text(extent={{-52,-80},{-8,-96}}, textColor={0,127,255}, horizontalAlignment=TextAlignment.Left, textString="CHWS"),
      Text(extent={{8,-80},{52,-96}}, textColor={0,127,255}, horizontalAlignment=TextAlignment.Right, textString="CHWR"),
      Text(extent={{20,97},{96,83}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="QCoi"),
      Text(extent={{20,77},{96,63}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="PFan"),
      Text(extent={{20,57},{96,43}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="PReh"),
      Text(extent={{20,37},{96,23}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="PBui"),
      Text(extent={{20,17},{96,3}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="TSup"),
      Text(extent={{20,-3},{96,-17}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="TSupSet"),
      Text(extent={{20,-23},{96,-37}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="TZon"),
      Text(extent={{20,-43},{96,-57}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="phiZon"),
      Text(extent={{20,-63},{96,-77}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="yCoo"),
      Text(extent={{20,-83},{96,-97}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Right, textString="yVal")}),
    Documentation(info="<html>
<p>
Air side of the Case&nbsp;06 office: one AHU (outdoor air, relief, mixing plenum, blow-through supply fan,
wet chilled water coil with a two-way equal-percentage valve) and five VAV boxes with electric reheat
(<code>HVACDRL.Case05.VAVBox</code>), one per zone (<code>Zone</code>). The chilled water enters at
<code>port_a</code> and leaves at <code>port_b</code>, so that the coil can be connected to a plant.
The supply air set point follows ASHRAE Guideline&nbsp;36 (5.16.2): trim and respond between 12.5 and 18&nbsp;&deg;C
from the zone cooling requests, combined with outdoor air reset. The valve holds that set point.
</p>
</html>"));
end AirSystem;
