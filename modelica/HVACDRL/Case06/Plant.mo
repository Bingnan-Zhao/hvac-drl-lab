within HVACDRL.Case06;
model Plant
  "Chilled water plant: two air-cooled chillers with their own primary pumps, a stratified chilled water tank as decoupler, and a secondary pump"
  replaceable package MediumW = Buildings.Media.Water "Water";
  package MediumA = Buildings.Media.Air "Air through the condensers";

  parameter Integer nChi=2 "Number of chillers";
  parameter Modelica.Units.SI.HeatFlowRate QChi_nominal=60E3 "Cooling capacity of one chiller at rating conditions";
  parameter Modelica.Units.SI.Temperature TCHWSup=273.15 + 6 "Chilled water supply set point";
  parameter Modelica.Units.SI.TemperatureDifference dTChi_nominal=5 "Design temperature difference of the evaporator";
  parameter Modelica.Units.SI.MassFlowRate mChi_nominal=QChi_nominal/(4186*dTChi_nominal)
    "Design evaporator flow of one chiller";
  parameter Real yPriMin=0.3 "Minimum evaporator flow fraction of a running chiller";
  parameter Real yPriMax=1.15 "Maximum evaporator flow fraction of a running chiller";
  parameter Modelica.Units.SI.PressureDifference dpPri_nominal=50E3 "Head of a primary pump (evaporator and piping)";
  parameter Modelica.Units.SI.MassFlowRate mSec_nominal=6.0 "Design secondary (load) flow";
  parameter Modelica.Units.SI.PressureDifference dpSec=90E3 "Head of the secondary pump (load branch and piping)";
  parameter Modelica.Units.SI.Volume VTan=40 "Volume of the chilled water tank";
  parameter Modelica.Units.SI.Length hTan=4 "Height of the tank";
  parameter Integer nSeg=10 "Number of tank segments";
  parameter Modelica.Units.SI.Temperature TTan_start=273.15 + 12 "Initial tank temperature (fully discharged)";
  parameter Modelica.Units.SI.Temperature TTanRef=273.15 + 12 "Reference temperature of the stored cooling energy";

  parameter Buildings.Fluid.Chillers.Data.ElectricEIR.ElectricEIRChiller_York_YCAL0033EE_101kW_3_1COP_AirCooled datChi(
    QEva_flow_nominal=-QChi_nominal, mEva_flow_nominal=mChi_nominal,
    mCon_flow_nominal=1.2*9.4389*QChi_nominal/100582)
    "York YCAL air-cooled chiller curves, scaled to the capacity of this plant"
    annotation (Placement(transformation(extent={{-150,140},{-130,160}})));

  // ---------------- Connectors ----------------
  Buildings.BoundaryConditions.WeatherData.Bus weaBus "Weather data"
    annotation (Placement(transformation(extent={{-170,110},{-150,130}}), iconTransformation(extent={{-110,90},{-90,110}})));
  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = MediumW) "Chilled water return from the load"
    annotation (Placement(transformation(extent={{150,-70},{170,-50}}), iconTransformation(extent={{90,-70},{110,-50}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = MediumW) "Chilled water supply to the load"
    annotation (Placement(transformation(extent={{150,50},{170,70}}), iconTransformation(extent={{90,50},{110,70}})));
  Modelica.Blocks.Interfaces.RealInput uChi[nChi](each unit="1") "Chiller on (1) or off (0)"
    annotation (Placement(transformation(extent={{-200,30},{-160,70}}), iconTransformation(extent={{-140,40},{-100,80}})));
  Modelica.Blocks.Interfaces.RealInput mPriSet(unit="kg/s")
    "Total primary (chiller) flow set point; the difference to the secondary flow charges (+) or discharges (-) the tank"
    annotation (Placement(transformation(extent={{-200,-10},{-160,30}}), iconTransformation(extent={{-140,-20},{-100,20}})));
  Modelica.Blocks.Interfaces.RealInput uSec(unit="1") "Secondary pump on (1) or off (0)"
    annotation (Placement(transformation(extent={{-200,-150},{-160,-110}}), iconTransformation(extent={{-140,-80},{-100,-40}})));
  Modelica.Blocks.Interfaces.RealOutput PChi(unit="W") "Electric power of the chillers (incl. condenser fans)"
    annotation (Placement(transformation(extent={{160,140},{180,160}}), iconTransformation(extent={{100,90},{120,110}})));
  Modelica.Blocks.Interfaces.RealOutput PPum(unit="W") "Electric power of all pumps"
    annotation (Placement(transformation(extent={{160,125},{180,145}}), iconTransformation(extent={{100,70},{120,90}})));
  Modelica.Blocks.Interfaces.RealOutput QChi(unit="W") "Cooling delivered by the chillers"
    annotation (Placement(transformation(extent={{160,110},{180,130}}), iconTransformation(extent={{100,30},{120,50}})));
  Modelica.Blocks.Interfaces.RealOutput ETan(unit="J") "Cooling energy stored in the tank (relative to TTanRef)"
    annotation (Placement(transformation(extent={{160,95},{180,115}}), iconTransformation(extent={{100,10},{120,30}})));
  Modelica.Blocks.Interfaces.RealOutput TTan[nSeg](each unit="K", each displayUnit="degC") "Tank temperatures, top to bottom"
    annotation (Placement(transformation(extent={{160,80},{180,100}}), iconTransformation(extent={{100,-10},{120,10}})));
  Modelica.Blocks.Interfaces.RealOutput TSup(unit="K", displayUnit="degC") "Chilled water supply temperature to the load"
    annotation (Placement(transformation(extent={{160,-100},{180,-80}}), iconTransformation(extent={{100,-30},{120,-10}})));
  Modelica.Blocks.Interfaces.RealOutput TRet(unit="K", displayUnit="degC") "Chilled water return temperature from the load"
    annotation (Placement(transformation(extent={{160,-115},{180,-95}}), iconTransformation(extent={{100,-50},{120,-30}})));
  Modelica.Blocks.Interfaces.RealOutput mSec(unit="kg/s") "Secondary (load) flow"
    annotation (Placement(transformation(extent={{160,-130},{180,-110}}), iconTransformation(extent={{100,-90},{120,-70}})));
  Modelica.Blocks.Interfaces.RealOutput mPri(unit="kg/s") "Primary (chiller) flow"
    annotation (Placement(transformation(extent={{160,-145},{180,-125}}), iconTransformation(extent={{100,-110},{120,-90}})));

  // ---------------- Chillers with air-cooled condensers ----------------
  Buildings.Fluid.Chillers.ElectricEIR chi[nChi](
    redeclare each package Medium1 = MediumA, redeclare each package Medium2 = MediumW,
    each per=datChi, each dp1_nominal=0, each dp2_nominal=30E3,
    each T2_start=TTan_start)
    "Air-cooled chillers (default DynamicFreeInitial: the condenser air outlet is at a fixed pressure)"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-20,40})));
  Buildings.Fluid.Sources.MassFlowSource_WeatherData souCon[nChi](
    redeclare each package Medium = MediumA, each use_m_flow_in=true, each nPorts=1)
    "Outdoor air through the condensers"
    annotation (Placement(transformation(extent={{-90,90},{-70,110}})));
  Buildings.Fluid.Sources.Outside sinCon(redeclare package Medium = MediumA, nPorts=nChi) "Condenser air outlet"
    annotation (Placement(transformation(extent={{60,90},{40,110}})));
  Modelica.Blocks.Sources.RealExpression mConSet[nChi](y={uChi[i]*datChi.mCon_flow_nominal for i in 1:nChi})
    "Condenser fans run with the chiller"
    annotation (Placement(transformation(extent={{-130,100},{-110,120}})));
  Modelica.Blocks.Sources.BooleanExpression onChi[nChi](y={uChi[i] > 0.5 for i in 1:nChi}) "Chiller on"
    annotation (Placement(transformation(extent={{-70,60},{-50,80}})));
  Modelica.Blocks.Sources.Constant TSet(k=TCHWSup) "Chilled water supply set point"
    annotation (Placement(transformation(extent={{-70,10},{-50,30}})));

  // ---------------- Primary pumps ----------------
  Buildings.Fluid.Movers.Preconfigured.FlowControlled_m_flow pumPri[nChi](
    redeclare each package Medium = MediumW, each m_flow_nominal=mChi_nominal, each dp_nominal=dpPri_nominal,
    each energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyState)
    "Primary pumps, one per chiller"
    annotation (Placement(transformation(extent={{30,-50},{10,-30}})));
  Modelica.Blocks.Sources.RealExpression mPriSetChi[nChi](
    y={if uChi[i] > 0.5 then min(yPriMax*mChi_nominal, max(yPriMin*mChi_nominal, max(0, mPriSet)/max(1, nOn))) else 0
       for i in 1:nChi})
    "Flow set point of each running chiller (equal share, within the allowed evaporator flow range)"
    annotation (Placement(transformation(extent={{-10,-20},{10,0}})));
  Real nOn=sum({if uChi[i] > 0.5 then 1 else 0 for i in 1:nChi}) "Number of running chillers";

  // ---------------- Tank, secondary pump, pressure reference ----------------
  Buildings.Fluid.Storage.Stratified tanSto(
    redeclare package Medium = MediumW, m_flow_nominal=mSec_nominal, VTan=VTan, hTan=hTan, dIns=0.1, nSeg=nSeg,
    T_start=TTan_start) "Chilled water tank (top: warm return side, bottom: cold supply side)"
    annotation (Placement(transformation(extent={{70,-10},{90,10}})));
  Buildings.HeatTransfer.Sources.PrescribedTemperature TAmb "Outdoor air temperature around the tank"
    annotation (Placement(transformation(extent={{110,20},{100,30}})));
  Buildings.Fluid.Movers.Preconfigured.FlowControlled_dp pumSec(
    redeclare package Medium = MediumW, m_flow_nominal=mSec_nominal, dp_nominal=dpSec,
    energyDynamics=Modelica.Fluid.Types.Dynamics.SteadyState) "Secondary (load) pump"
    annotation (Placement(transformation(extent={{100,50},{120,70}})));
  Modelica.Blocks.Sources.RealExpression dpSecSet(y=uSec*dpSec) "Secondary pump head"
    annotation (Placement(transformation(extent={{80,80},{100,90}})));
  Buildings.Fluid.Sources.Boundary_pT bou(redeclare package Medium = MediumW, p=300000, nPorts=1)
    "Pressure reference (expansion vessel)"
    annotation (Placement(transformation(extent={{140,-40},{120,-20}})));
  Buildings.Fluid.Sensors.TemperatureTwoPort senTSup(redeclare package Medium = MediumW, m_flow_nominal=mSec_nominal,
    T_start=TTan_start) "Supply temperature to the load"
    annotation (Placement(transformation(extent={{130,50},{150,70}})));
  Buildings.Fluid.Sensors.TemperatureTwoPort senTRet(redeclare package Medium = MediumW, m_flow_nominal=mSec_nominal,
    T_start=TTan_start) "Return temperature from the load"
    annotation (Placement(transformation(extent={{140,-70},{120,-50}})));
  Modelica.Blocks.Sources.RealExpression PChiExp(y=sum(chi.P))
    annotation (Placement(transformation(extent={{130,145},{150,155}})));
  Modelica.Blocks.Sources.RealExpression PPumExp(y=sum(pumPri.P) + pumSec.P)
    annotation (Placement(transformation(extent={{130,130},{150,140}})));
  Modelica.Blocks.Sources.RealExpression QChiExp(y=-sum(chi.QEva_flow))
    annotation (Placement(transformation(extent={{130,115},{150,125}})));
  Modelica.Blocks.Sources.RealExpression ETanExp(
    y=sum(4186*995*VTan/nSeg*(TTanRef - tanSto.vol[i].T) for i in 1:nSeg))
    annotation (Placement(transformation(extent={{130,100},{150,110}})));
  Modelica.Blocks.Sources.RealExpression TTanExp[nSeg](y=tanSto.vol.T)
    annotation (Placement(transformation(extent={{130,85},{150,95}})));
  Modelica.Blocks.Sources.RealExpression TSupExp(y=senTSup.T)
    annotation (Placement(transformation(extent={{130,-95},{150,-85}})));
  Modelica.Blocks.Sources.RealExpression TRetExp(y=senTRet.T)
    annotation (Placement(transformation(extent={{130,-110},{150,-100}})));
  Modelica.Blocks.Sources.RealExpression mSecExp(y=pumSec.m_flow)
    annotation (Placement(transformation(extent={{130,-125},{150,-115}})));
  Modelica.Blocks.Sources.RealExpression mPriExp(y=sum(pumPri.m_flow))
    annotation (Placement(transformation(extent={{130,-140},{150,-130}})));

equation
  for i in 1:nChi loop
    connect(weaBus, souCon[i].weaBus)
      annotation (Line(points={{-160,120},{-100,120},{-100,100.2},{-90,100.2}}, color={255,204,51}, thickness=0.5));
    connect(mConSet[i].y, souCon[i].m_flow_in) annotation (Line(points={{-109,110},{-92,110},{-92,108}}, color={0,0,127}));
    connect(souCon[i].ports[1], chi[i].port_a1) annotation (Line(points={{-70,100},{-40,100},{-40,46},{-30,46}}, color={0,127,255}));
    connect(chi[i].port_b1, sinCon.ports[i]) annotation (Line(points={{-10,46},{0,46},{0,100},{40,100}}, color={0,127,255}));
    connect(onChi[i].y, chi[i].on) annotation (Line(points={{-49,70},{-40,70},{-40,43},{-32,43}}, color={255,0,255}));
    connect(TSet.y, chi[i].TSet) annotation (Line(points={{-49,20},{-40,20},{-40,37},{-32,37}}, color={0,0,127}));
    connect(mPriSetChi[i].y, pumPri[i].m_flow_in) annotation (Line(points={{11,-10},{20,-10},{20,-28}}, color={0,0,127}));
    // return header -> primary pump -> evaporator -> supply header
    connect(senTRet.port_b, pumPri[i].port_a) annotation (Line(points={{120,-60},{40,-60},{40,-40},{30,-40}}, color={0,127,255}));
    connect(pumPri[i].port_b, chi[i].port_a2) annotation (Line(points={{10,-40},{0,-40},{0,34},{-10,34}}, color={0,127,255}));
    connect(chi[i].port_b2, pumSec.port_a) annotation (Line(points={{-30,34},{-40,34},{-40,60},{100,60}}, color={0,127,255}));
  end for;
  connect(weaBus, sinCon.weaBus)
    annotation (Line(points={{-160,120},{70,120},{70,100.2},{60,100.2}}, color={255,204,51}, thickness=0.5));
  // tank between the headers: bottom on the supply header, top on the return header
  connect(tanSto.port_b, pumSec.port_a) annotation (Line(points={{90,0},{94,0},{94,60},{100,60}}, color={0,127,255}));
  connect(tanSto.port_a, senTRet.port_b) annotation (Line(points={{70,0},{60,0},{60,-60},{120,-60}}, color={0,127,255}));
  connect(bou.ports[1], senTRet.port_b) annotation (Line(points={{120,-30},{110,-30},{110,-60},{120,-60}}, color={0,127,255}));
  connect(weaBus.TDryBul, TAmb.T) annotation (Line(points={{-160,120},{-160,130},{116,130},{116,25},{111,25}}, color={255,204,51}, thickness=0.5));
  connect(TAmb.port, tanSto.heaPorSid) annotation (Line(points={{100,25},{80,25},{80,0},{85.6,0}}, color={191,0,0}));
  connect(TAmb.port, tanSto.heaPorTop) annotation (Line(points={{100,25},{82,25},{82,7.4}}, color={191,0,0}));
  connect(TAmb.port, tanSto.heaPorBot) annotation (Line(points={{100,25},{96,25},{96,-12},{82,-12},{82,-7.4}}, color={191,0,0}));
  connect(dpSecSet.y, pumSec.dp_in) annotation (Line(points={{101,85},{110,85},{110,72}}, color={0,0,127}));
  connect(pumSec.port_b, senTSup.port_a) annotation (Line(points={{120,60},{130,60}}, color={0,127,255}));
  connect(senTSup.port_b, port_b) annotation (Line(points={{150,60},{160,60}}, color={0,127,255}));
  connect(port_a, senTRet.port_a) annotation (Line(points={{160,-60},{140,-60}}, color={0,127,255}));
  connect(PChiExp.y, PChi) annotation (Line(points={{151,150},{170,150}}, color={0,0,127}));
  connect(PPumExp.y, PPum) annotation (Line(points={{151,135},{170,135}}, color={0,0,127}));
  connect(QChiExp.y, QChi) annotation (Line(points={{151,120},{170,120}}, color={0,0,127}));
  connect(ETanExp.y, ETan) annotation (Line(points={{151,105},{170,105}}, color={0,0,127}));
  connect(TTanExp.y, TTan) annotation (Line(points={{151,90},{170,90}}, color={0,0,127}));
  connect(TSupExp.y, TSup) annotation (Line(points={{151,-90},{170,-90}}, color={0,0,127}));
  connect(TRetExp.y, TRet) annotation (Line(points={{151,-105},{170,-105}}, color={0,0,127}));
  connect(mSecExp.y, mSec) annotation (Line(points={{151,-120},{170,-120}}, color={0,0,127}));
  connect(mPriExp.y, mPri) annotation (Line(points={{151,-135},{170,-135}}, color={0,0,127}));
  annotation (
    Diagram(coordinateSystem(extent={{-200,-160},{180,170}}), graphics={
      Text(extent={{-156,58},{-100,44}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="uChi is used in onChi, mConSet, mPriSetChi"),
      Text(extent={{-156,18},{-100,4}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="mPriSet is used in mPriSetChi"),
      Text(extent={{-156,-122},{-100,-136}}, textColor={128,128,128}, horizontalAlignment=TextAlignment.Left, textString="uSec is used in dpSecSet")}),
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}), graphics={
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={0,0,127}, fillColor={255,255,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-150,140},{150,105}}, textColor={0,0,255}, textString="%name"),
      Rectangle(extent={{-30,40},{10,-40}}, lineColor={0,127,255}, fillColor={170,213,255}, fillPattern=FillPattern.Solid),
      Text(extent={{-30,10},{10,-10}}, textColor={0,0,127}, textString="CH x2"),
      Rectangle(extent={{30,50},{70,-50}}, lineColor={0,127,255}, fillColor={0,127,255}, fillPattern=FillPattern.Solid),
      Text(extent={{30,10},{70,-10}}, textColor={255,255,255}, textString="TES"),
      Text(extent={{-96,67},{-40,53}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="uChi"),
      Text(extent={{-96,7},{-40,-7}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="mPriSet"),
      Text(extent={{-96,-53},{-40,-67}}, textColor={0,0,127}, horizontalAlignment=TextAlignment.Left, textString="uSec")}),
    Documentation(info="<html>
<p>
Two air-cooled chillers (<code>ElectricEIR</code>, York YCAL curves scaled to <code>QChi_nominal</code>), each with its own
variable-speed primary pump, supply chilled water at 6 &deg;C. A stratified tank connects the supply header (tank bottom)
and the return header (tank top), so it acts as decoupler: when the primary flow exceeds the secondary flow the surplus
of cold water charges the tank; when it is smaller the tank makes up the difference (discharge).
The supervisory controller (rule or DRL agent) sets which chillers run (<code>uChi</code>) and the total primary flow
(<code>mPriSet</code>). The secondary pump keeps a constant head while the AHU runs.
</p>
</html>"));
end Plant;
