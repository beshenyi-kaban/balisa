--  Smoke test for Balisa.MA.

with Ada.Text_IO;   use Ada.Text_IO;
with Ada.Real_Time; use Ada.Real_Time;
with Balisa.Types;  use Balisa.Types;
with Balisa.MA;     use Balisa.MA;

procedure Test_MA is
   Cur     : MA_Record := Null_MA;
   New_MA  : MA_Record := Null_MA;
   Now_T   : constant Timestamp := Clock;
   Ok      : Boolean;
begin
   New_MA.Eoa            := 100_000;   -- 1 km
   New_MA.Section_Count  := 1;
   New_MA.Sections (1)   := (Length => 100_000, V_Loa => 0, T_Section => 0);
   New_MA.T_Ma_Expiry    := Now_T + Milliseconds (60_000);

   Update (Cur, New_MA, Front_End_Cm => 0, Now_T => Now_T, Accepted => Ok);
   Put_Line ("first update accepted: " & Boolean'Image (Ok));

   --  Try shortening - should be rejected.
   declare
      Shorter : MA_Record := New_MA;
   begin
      Shorter.Eoa := 50_000;
      Update (Cur, Shorter, Front_End_Cm => 10_000,
              Now_T => Now_T, Accepted => Ok);
      Put_Line ("shortening accepted: " & Boolean'Image (Ok));
   end;

   --  Overrun check at exact EOA.
   Put_Line ("overrun at EOA: " &
             Boolean'Image (Has_Overrun (Cur, Cur.Eoa)));
end Test_MA;
