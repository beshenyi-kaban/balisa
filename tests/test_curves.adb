--  Smoke test for Balisa.Curves. Not a certified test suite.

with Ada.Text_IO;     use Ada.Text_IO;
with Balisa.Types;    use Balisa.Types;
with Balisa.Curves;   use Balisa.Curves;

procedure Test_Curves is
   M : constant Brake_Model :=
     (A_Brake_Emerg => 900,
      A_Brake_Serv  => 600,
      T_Brake_Build => 1500,
      Gradient_Pmil => 0);
   V_W, V_S, V_E : Speed_Mms;
begin
   for D_M in 1 .. 20 loop
      Compute_Curves
        (Model     => M,
         D_To_Eoa  => Distance_Cm (D_M * 100 * 100),
         V_Warning => V_W,
         V_Sbi     => V_S,
         V_Ebi     => V_E);
      Put_Line
        ("d=" & Integer'Image (D_M * 100) & "m  " &
         "V_W="   & Float'Image (To_Kmh (V_W)) &
         "  V_S=" & Float'Image (To_Kmh (V_S)) &
         "  V_E=" & Float'Image (To_Kmh (V_E)));
   end loop;
end Test_Curves;
