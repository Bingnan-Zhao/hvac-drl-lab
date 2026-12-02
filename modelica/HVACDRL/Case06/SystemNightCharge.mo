within HVACDRL.Case06;
model SystemNightCharge
  "Case 06 with a simple time rule: charge the tank 00:00-06:00 on weekdays, discharge 13:00-18:00 (check of the storage loop)"
  extends Modelica.Icons.Example;
  System sys "Coupled model" annotation (Placement(transformation(extent={{20,-20},{60,20}})));
  Modelica.Blocks.Sources.RealExpression yTan(
    y=if mod(floor(time/86400), 7) >= 1 and mod(floor(time/86400), 7) <= 5 then
        (if mod(time, 86400) < 6*3600 then 1 elseif mod(time, 86400) >= 13*3600 and mod(time, 86400) < 18*3600 then -1 else 0)
      else 0)
    "Weekday night charge, afternoon discharge (day 0 = Sunday)" annotation (Placement(transformation(extent={{-40,-10},{-20,10}})));
equation
  connect(yTan.y, sys.yTan) annotation (Line(points={{-19,0},{16,0}}, color={0,0,127}));
  annotation (experiment(StartTime=0, StopTime=691200, Interval=600, Tolerance=1e-06),
    Documentation(info="<html><p>Hottest week of the weather file (1-8 January).</p></html>"));
end SystemNightCharge;
