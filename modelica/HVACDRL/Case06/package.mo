within HVACDRL;
package Case06 "Case 06: air-cooled chillers, chilled water storage and rooftop PV for a two-storey office"
  extends Modelica.Icons.ExamplesPackage;

  annotation (Documentation(info="<html>
<ul>
<li><a href=\"modelica://HVACDRL.Case06.Zone\">Zone</a>: one orientation of both storeys (MixedAir, NCC 2022 Section J constructions).</li>
<li><a href=\"modelica://HVACDRL.Case06.AirSystem\">AirSystem</a>: AHU with chilled water coil and valve, five VAV boxes, five zones, G36 supply air reset.</li>
<li><a href=\"modelica://HVACDRL.Case06.Schedules\">Schedules</a>: weekly office schedules.</li>
<li><a href=\"modelica://HVACDRL.Case06.Plant\">Plant</a>: two air-cooled chillers, primary pumps, stratified tank as decoupler, secondary pump.</li>
<li><a href=\"modelica://HVACDRL.Case06.System\">System</a>: coupled model with PV; one input <code>yTan</code> (tank charge/discharge rate) for the supervisory controller (exported as FMU).</li>
<li><a href=\"modelica://HVACDRL.Case06.AirSystemIdealCHW\">AirSystemIdealCHW</a>: air side with an ideal chilled water source (sizing check).</li>
<li><a href=\"modelica://HVACDRL.Case06.SystemBaseline\">SystemBaseline</a>: tank idle (reference).</li>
<li><a href=\"modelica://HVACDRL.Case06.SystemNightCharge\">SystemNightCharge</a>: night charging, afternoon discharge (check of the storage loop).</li>
</ul>
</html>"));
end Case06;
