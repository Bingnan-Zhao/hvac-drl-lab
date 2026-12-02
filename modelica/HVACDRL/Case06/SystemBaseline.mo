within HVACDRL.Case06;
model SystemBaseline "Case 06 without storage use (yTan = 0): reference for the rules and the DRL agent"
  extends Modelica.Icons.Example;
  System sys "Coupled model" annotation (Placement(transformation(extent={{20,-20},{60,20}})));
  Modelica.Blocks.Sources.Constant yTan(k=0) "Tank idle" annotation (Placement(transformation(extent={{-40,-10},{-20,10}})));
equation
  connect(yTan.y, sys.yTan) annotation (Line(points={{-19,0},{16,0}}, color={0,0,127}));
  annotation (experiment(StartTime=0, StopTime=691200, Interval=600, Tolerance=1e-06),
    Documentation(info="<html><p>Hottest week of the weather file (1-8 January), tank idle.</p></html>"));
end SystemBaseline;
