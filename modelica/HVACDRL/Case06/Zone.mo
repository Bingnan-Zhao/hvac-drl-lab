within HVACDRL.Case06;
model Zone "Thermal zone of a two-storey office: one orientation of both storeys in one MixedAir room"
  replaceable package Medium = Buildings.Media.Air "Air";

  parameter Modelica.Units.SI.Area AFlo "Floor area of the zone (both storeys)";
  parameter Integer nSto=2 "Number of storeys merged into this zone";
  parameter Modelica.Units.SI.Height hRoo=2.7 "Room height (floor to ceiling)";
  parameter Modelica.Units.SI.Height hFlo=3.6 "Floor-to-floor height (facade height per storey)";
  parameter Boolean haveWin=true "true: one exterior facade with windows";
  parameter Modelica.Units.SI.Angle azi=Buildings.Types.Azimuth.N "Azimuth of the facade";
  parameter Modelica.Units.SI.Length lFac=40 "Facade length per storey";
  parameter Real winWalRat=0.4 "Window to gross wall ratio";
  parameter Modelica.Units.SI.Length hWinGla=1.8 "Window height";
  parameter Modelica.Units.SI.Length depOve=0 "Depth of the horizontal overhang above the windows (0: none)";
  parameter Real occDen(unit="1/m2")=0.1 "Occupant density at full occupancy (10 m2 per person)";
  parameter Modelica.Units.SI.Power qSenPer=75 "Sensible heat gain per occupant";
  parameter Modelica.Units.SI.Power qLatPer=55 "Latent heat gain per occupant";
  parameter Modelica.Units.SI.HeatFlux qLig=4.5 "Lighting power density at full use";
  parameter Modelica.Units.SI.HeatFlux qEqu=15 "Equipment power density at full use";
  parameter Modelica.Units.SI.Temperature TGro=273.15 + 20.5 "Ground temperature below the slab";
  parameter Modelica.Units.SI.MassFlowRate m_flow_nominal "Design air flow (for the return grille)";
  parameter Modelica.Units.SI.PressureDifference dpRet_nominal=40 "Pressure drop of return grille and duct at design flow";
  parameter Modelica.Units.SI.Temperature T_start=273.15 + 24 "Initial temperature";
  final parameter Integer nWin=if haveWin then 1 else 0 "Number of exterior facades";
  final parameter Modelica.Units.SI.Area AFac=lFac*hFlo*nSto "Gross facade area (both storeys)";

  // ---------------------------------------------------------------- materials and constructions (NCC 2022 Section J, climate zone 2)
  parameter Buildings.HeatTransfer.Data.Solids.Concrete matConPan(x=0.15, k=1.4, c=900, d=2300, nStaRef=4)
    "Precast concrete panel" annotation (Placement(transformation(extent={{100,96},{114,110}})));
  parameter Buildings.HeatTransfer.Data.Solids.InsulationBoard matInsWal(x=0.037, k=0.035, c=1200, d=30, nStaRef=2)
    "Wall insulation (R1.06)" annotation (Placement(transformation(extent={{118,96},{132,110}})));
  parameter Buildings.HeatTransfer.Data.Solids.InsulationBoard matInsRoo(x=0.12, k=0.035, c=1200, d=30, nStaRef=3)
    "Roof insulation (R3.43)" annotation (Placement(transformation(extent={{136,96},{150,110}})));
  parameter Buildings.HeatTransfer.Data.Solids.Steel matDec(x=0.001, nStaRef=1) "Metal roof deck"
    annotation (Placement(transformation(extent={{100,80},{114,94}})));
  parameter Buildings.HeatTransfer.Data.Solids.GypsumBoard matGyp(x=0.013, k=0.17, c=1090, d=800, nStaRef=1)
    "Plasterboard" annotation (Placement(transformation(extent={{118,80},{132,94}})));
  parameter Buildings.HeatTransfer.Data.Solids.Concrete matSla(x=0.15, k=1.4, c=900, d=2300, nStaRef=5)
    "Concrete slab" annotation (Placement(transformation(extent={{136,80},{150,94}})));
  parameter Buildings.HeatTransfer.Data.Solids.Plywood matFur(x=0.02, nStaRef=2) "Furniture"
    annotation (Placement(transformation(extent={{100,64},{114,78}})));
  parameter Buildings.HeatTransfer.Data.OpaqueConstructions.Generic conExtWal(
    final nLay=3, material={matConPan, matInsWal, matGyp}, absSol_a=0.6)
    "Exterior wall, total R about 1.4 incl. air films" annotation (Placement(transformation(extent={{118,64},{132,78}})));
  parameter Buildings.HeatTransfer.Data.OpaqueConstructions.Generic conRoo(
    final nLay=3, material={matDec, matInsRoo, matGyp}, absSol_a=0.45)
    "Metal roof with insulation and plasterboard ceiling, total R about 3.7" annotation (Placement(transformation(extent={{136,64},{150,78}})));
  parameter Buildings.HeatTransfer.Data.OpaqueConstructions.Generic conSla(final nLay=1, material={matSla})
    "Slab (ground floor and intermediate floor)" annotation (Placement(transformation(extent={{100,48},{114,62}})));
  parameter Buildings.HeatTransfer.Data.OpaqueConstructions.Generic conFur(final nLay=1, material={matFur})
    "Internal mass of furniture" annotation (Placement(transformation(extent={{118,48},{132,62}})));
  parameter Buildings.HeatTransfer.Data.Glasses.Generic glaLowE(
    x=0.006, tauSol={0.40}, rhoSol_a={0.30}, rhoSol_b={0.30}, absIR_a=0.84, absIR_b=0.10)
    "Outer pane with low-e coating on the cavity side" annotation (Placement(transformation(extent={{136,48},{150,62}})));
  parameter Buildings.HeatTransfer.Data.GlazingSystems.Generic glaSys(
    final glass={glaLowE, Buildings.HeatTransfer.Data.Glasses.ID103()},
    final gas={Buildings.HeatTransfer.Data.Gases.Air(x=0.0127)},
    UFra=3.0, shade=Buildings.HeatTransfer.Data.Shades.Gray(),
    haveExteriorShade=false, haveInteriorShade=false)
    "Low-e double glazing, thermally broken aluminium frame" annotation (Placement(transformation(extent={{100,32},{114,46}})));

  // ---------------------------------------------------------------- connectors
  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Supply air from the VAV box"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-150,-50}), iconTransformation(extent={{-10,90},{10,110}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Return air"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={-150,-90}), iconTransformation(extent={{-10,-110},{10,-90}})));
  Modelica.Blocks.Interfaces.RealInput occ(final unit="1") "Occupancy fraction"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-150,46}), iconTransformation(extent={{-140,50},{-100,90}})));
  Modelica.Blocks.Interfaces.RealInput lig(final unit="1") "Lighting use fraction"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-150,30}), iconTransformation(extent={{-140,0},{-100,40}})));
  Modelica.Blocks.Interfaces.RealInput equ(final unit="1") "Equipment use fraction"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={-150,14}), iconTransformation(extent={{-140,-50},{-100,-10}})));
  Buildings.BoundaryConditions.WeatherData.Bus weaBus "Weather data"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={60,110}), iconTransformation(extent={{50,90},{70,110}})));
  Modelica.Blocks.Interfaces.RealOutput TZon(final unit="K", displayUnit="degC") "Zone air temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={150,30}), iconTransformation(extent={{100,30},{120,50}})));
  Modelica.Blocks.Interfaces.RealOutput phi(final unit="1") "Zone relative humidity"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={150,-10}), iconTransformation(extent={{100,-50},{120,-30}})));
  Modelica.Blocks.Interfaces.RealOutput PEle(final unit="W") "Electric power of lighting and equipment"
    annotation (Placement(transformation(extent={{-8,-8},{8,8}}, origin={150,-40}), iconTransformation(extent={{100,-90},{120,-70}})));

  // ---------------------------------------------------------------- room
  Buildings.ThermalZones.Detailed.MixedAir roo(
    redeclare package Medium = Medium, AFlo=AFlo, hRoo=hRoo,
    nConExt=1,
    datConExt(layers={conRoo}, A={AFlo/nSto}, til={Buildings.Types.Tilt.Ceiling}, azi={Buildings.Types.Azimuth.S}),
    nConExtWin=nWin,
    datConExtWin(
      each layers=conExtWal, each A=if haveWin then AFac else 0, each glaSys=glaSys,
      each hWin=hWinGla, each wWin=if haveWin then winWalRat*AFac/hWinGla else 0, each fFra=0.1,
      each ove(wL=0.5, wR=0.5, gap=0.3, dep=depOve),
      each til=Buildings.Types.Tilt.Wall, each azi=azi),
    nConPar=2,
    datConPar(layers={conSla, conFur}, A={AFlo/nSto*(nSto - 1), AFlo},
      til={Buildings.Types.Tilt.Floor, Buildings.Types.Tilt.Wall}),
    nConBou=1,
    datConBou(layers={conSla}, A={AFlo/nSto}, til={Buildings.Types.Tilt.Floor}, each stateAtSurface_a=false),
    nSurBou=0, nPorts=3,
    energyDynamics=Modelica.Fluid.Types.Dynamics.FixedInitial, T_start=T_start)
    "Room: roof, facade with windows, ground slab, intermediate slab, furniture (ports: 1 return, 2 supply, 3 humidity sensor)"
    annotation (Placement(transformation(extent={{-40,-40},{40,40}}, origin={0,10})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature gro(T=TGro) "Ground below the slab"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={60,-70})));
  Modelica.Blocks.Sources.RealExpression qRad(
    y=occ*occDen*qSenPer*0.5 + lig*qLig*0.5 + equ*qEqu*0.3) "Radiant internal gain per m2"
    annotation (Placement(transformation(extent={{-12,-6},{12,6}}, origin={-84,36})));
  Modelica.Blocks.Sources.RealExpression qCon(
    y=occ*occDen*qSenPer*0.5 + lig*qLig*0.5 + equ*qEqu*0.7) "Convective internal gain per m2"
    annotation (Placement(transformation(extent={{-12,-6},{12,6}}, origin={-84,24})));
  Modelica.Blocks.Sources.RealExpression qLat(y=occ*occDen*qLatPer) "Latent internal gain per m2"
    annotation (Placement(transformation(extent={{-12,-6},{12,6}}, origin={-84,12})));
  Modelica.Blocks.Sources.RealExpression PEleExp(y=AFlo*(lig*qLig + equ*qEqu)) "Lighting and equipment power"
    annotation (Placement(transformation(extent={{-12,-6},{12,6}}, origin={110,-40})));
  Modelica.Blocks.Sources.RealExpression uShaCon(y=0) "No shading device"
    annotation (Placement(transformation(extent={{-10,-5},{10,5}}, origin={-84,52})));
  Buildings.Fluid.FixedResistances.PressureDrop resRet(
    redeclare package Medium = Medium, m_flow_nominal=m_flow_nominal, dp_nominal=dpRet_nominal, linearized=true)
    "Return grille and return duct"
    annotation (Placement(transformation(extent={{10,-10},{-10,10}}, origin={-90,-90})));
  Buildings.Fluid.Sensors.RelativeHumidity senRH(redeclare package Medium = Medium, warnAboutOnePortConnection=false)
    "Room relative humidity"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={90,-10})));
  Modelica.Thermal.HeatTransfer.Sensors.TemperatureSensor senTZon "Room air temperature"
    annotation (Placement(transformation(extent={{-10,-10},{10,10}}, origin={90,30})));

equation
  connect(roo.ports[1], resRet.port_a)
    annotation (Line(points={{-30,-15.33},{-34,-15.33},{-34,-90},{-80,-90}}, color={0,127,255}));
  connect(resRet.port_b, port_b) annotation (Line(points={{-100,-90},{-150,-90}}, color={0,127,255}));
  connect(port_a, roo.ports[2])
    annotation (Line(points={{-150,-50},{-38,-50},{-38,-10},{-30,-10}}, color={0,127,255}));
  connect(roo.ports[3], senRH.port)
    annotation (Line(points={{-30,-4.67},{-36,-4.67},{-36,-60},{90,-60},{90,-20}}, color={0,127,255}));
  connect(senRH.phi, phi) annotation (Line(points={{101,-10},{150,-10}}, color={0,0,127}));
  connect(qRad.y, roo.qGai_flow[1]) annotation (Line(points={{-70.8,36},{-56,36},{-56,24.93},{-43.2,24.93}}, color={0,0,127}));
  connect(qCon.y, roo.qGai_flow[2]) annotation (Line(points={{-70.8,24},{-60,24},{-60,26},{-43.2,26}}, color={0,0,127}));
  connect(qLat.y, roo.qGai_flow[3]) annotation (Line(points={{-70.8,12},{-56,12},{-56,27.07},{-43.2,27.07}}, color={0,0,127}));
  for i in 1:nWin loop
    connect(uShaCon.y, roo.uSha[i]) annotation (Line(points={{-73,52},{-52,52},{-52,46},{-43.2,46}}, color={0,0,127}));
  end for;
  connect(gro.port, roo.surf_conBou[1]) annotation (Line(points={{50,-70},{12,-70},{12,-22}}, color={191,0,0}));
  connect(roo.heaPorAir, senTZon.port) annotation (Line(points={{-2,10},{60,10},{60,30},{80,30}}, color={191,0,0}));
  connect(senTZon.T, TZon) annotation (Line(points={{101,30},{150,30}}, color={0,0,127}));
  connect(PEleExp.y, PEle) annotation (Line(points={{123.2,-40},{150,-40}}, color={0,0,127}));
  connect(weaBus, roo.weaBus)
    annotation (Line(points={{60,110},{60,80},{35.8,80},{35.8,45.8}}, color={255,204,51}, thickness=0.5));
  annotation (
    Diagram(coordinateSystem(extent={{-160,-110},{160,120}})),
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}), graphics={
      Rectangle(extent={{-100,100},{100,-100}}, lineColor={95,95,95}, fillColor={95,95,95}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-86,86},{86,-86}}, lineColor={0,0,0}, fillColor={170,213,255}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{86,40},{100,-40}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid,
        visible=haveWin),
      Line(points={{-86,0},{86,0}}, color={95,95,95}, thickness=0.5),
      Text(extent={{-200,140},{-6,104}}, textColor={0,0,255}, horizontalAlignment=TextAlignment.Right, textString="%name"),
      Text(extent={{-80,20},{80,-20}}, textColor={0,0,0}, textString=DynamicSelect("", String(TZon-273.15, format=".1f"))),
      Text(extent={{-84,80},{-36,60}}, textColor={0,0,127}, textString="occ"),
      Text(extent={{-84,30},{-36,10}}, textColor={0,0,127}, textString="lig"),
      Text(extent={{-84,-20},{-36,-40}}, textColor={0,0,127}, textString="equ"),
      Text(extent={{30,52},{84,28}}, textColor={0,0,127}, textString="TZon"),
      Text(extent={{30,-28},{84,-52}}, textColor={0,0,127}, textString="phi"),
      Text(extent={{30,-68},{84,-92}}, textColor={0,0,127}, textString="PEle")}),
    Documentation(info="<html>
<p>
One orientation of a two-storey office, built on <code>Buildings.ThermalZones.Detailed.MixedAir</code>.
The perimeter (or core) rooms of both storeys that face the same direction are merged into one room.
Accordingly, half of the floor area is under the roof and half is on the ground slab; the intermediate slab
is internal thermal mass. Constructions follow the Deemed-to-Satisfy values of NCC 2022 Section J for
climate zone 2 (roof R3.7, wall R1.4 with low-e double glazing). Internal gains follow occupancy, lighting
and equipment schedules (inputs, 0..1).
</p>
</html>"));
end Zone;
