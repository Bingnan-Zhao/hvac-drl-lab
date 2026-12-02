within HVACDRL.Case06;
model AirSystemIdealCHW
  "Air side of the Case 06 office with Brisbane weather, office schedules and an ideal chilled water source (sizing check)"
  extends Modelica.Icons.Example;
  package MediumA = Buildings.Media.Air "Moist air";
  package MediumW = Buildings.Media.Water "Water";
  parameter String weaFil=Modelica.Utilities.Files.loadResource(
    "modelica://HVACDRL/Resources/weatherdata/AUS_QLD_Brisbane.Intl.AP.945780_TMYx.2011-2025.mos")
    "Weather data file";
  parameter Modelica.Units.SI.Temperature TCHW=273.15 + 6 "Chilled water supply temperature";

  Buildings.BoundaryConditions.WeatherData.ReaderTMY3 weaDat(filNam=weaFil, computeWetBulbTemperature=false)
    "Weather data reader" annotation (Placement(transformation(extent={{-90,50},{-70,70}})));
  Schedules sch "Office schedules" annotation (Placement(transformation(extent={{-90,-10},{-70,10}})));
  AirSystem air "Air side"
    annotation (Placement(transformation(extent={{-20,-20},{20,20}})));
  Buildings.Fluid.Sources.Boundary_pT souCHW(redeclare package Medium = MediumW, p=300000 + 80000, T=TCHW, nPorts=1)
    "Ideal chilled water supply" annotation (Placement(transformation(extent={{-60,-60},{-40,-40}})));
  Buildings.Fluid.Sources.Boundary_pT sinCHW(redeclare package Medium = MediumW, p=300000, nPorts=1)
    "Chilled water return" annotation (Placement(transformation(extent={{60,-60},{40,-40}})));
equation
  connect(weaDat.weaBus, air.weaBus)
    annotation (Line(points={{-70,60},{-20,60},{-20,20}}, color={255,204,51}, thickness=0.5));
  connect(sch.on, air.on) annotation (Line(points={{-69,6},{-46,6},{-46,12},{-24,12}}, color={0,0,127}));
  connect(sch.occ, air.occ) annotation (Line(points={{-69,2},{-44,2},{-44,4},{-24,4}}, color={0,0,127}));
  connect(sch.lig, air.lig) annotation (Line(points={{-69,-2},{-44,-2},{-44,-4},{-24,-4}}, color={0,0,127}));
  connect(sch.equ, air.equ) annotation (Line(points={{-69,-6},{-46,-6},{-46,-12},{-24,-12}}, color={0,0,127}));
  connect(souCHW.ports[1], air.port_a) annotation (Line(points={{-40,-50},{-12,-50},{-12,-20}}, color={0,127,255}));
  connect(air.port_b, sinCHW.ports[1]) annotation (Line(points={{12,-20},{12,-50},{40,-50}}, color={0,127,255}));
  annotation (experiment(StartTime=0, StopTime=691200, Interval=600, Tolerance=1e-06),
    Documentation(info="<html>
<p>Sizing check of the air side: hottest week of the weather file (1-8 January, starting on a Sunday), chilled water at 6 &deg;C from an ideal source.</p>
</html>"));
end AirSystemIdealCHW;
