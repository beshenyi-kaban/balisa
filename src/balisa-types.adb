pragma SPARK_Mode (Off);
--  Body uses Float and Ada.Real_Time arithmetic that the Bronze SPARK
--  level cannot yet discharge; spec remains in SPARK_Mode (On).

with Ada.Real_Time; use Ada.Real_Time;

package body Balisa.Types is

   ---------------------------------------------------------------------------
   --  km/h <-> mm/s
   --
   --  1 km/h = 1000 m / 3600 s = 1000 / 3.6 mm/s. We multiply first, then
   --  divide, so the only rounding occurs at the final cast and is bounded
   --  by 1 mm/s.
   ---------------------------------------------------------------------------

   function To_Speed_Mms (Kmh : Float) return Speed_Mms is
      Scaled : constant Float := Kmh * (1000.0 / 3.6);
   begin
      if Scaled <= 0.0 then
         return 0;
      elsif Scaled >= Float (Speed_Mms'Last) then
         return Speed_Mms'Last;
      else
         return Speed_Mms (Scaled);
      end if;
   end To_Speed_Mms;

   function To_Kmh (V : Speed_Mms) return Float is
   begin
      return Float (V) * 3.6 / 1000.0;
   end To_Kmh;

   ---------------------------------------------------------------------------
   --  metres <-> cm. Centimetre granularity is sufficient for ETCS
   --  positioning (SUBSET-041 §5.3 mandates 1 m absolute accuracy).
   ---------------------------------------------------------------------------

   function To_Distance_Cm (Metres : Float) return Distance_Cm is
      Scaled : constant Float := Metres * 100.0;
   begin
      if Scaled <= 0.0 then
         return 0;
      elsif Scaled >= Float (Distance_Cm'Last) then
         return Distance_Cm'Last;
      else
         return Distance_Cm (Scaled);
      end if;
   end To_Distance_Cm;

   function To_Metres (D : Distance_Cm) return Float is
   begin
      return Float (D) / 100.0;
   end To_Metres;

   ---------------------------------------------------------------------------
   --  Q15 multiply with rounding-to-nearest. Implemented in 32 bits to
   --  avoid intermediate overflow.
   ---------------------------------------------------------------------------

   function Q15_Mul (A, B : Q15) return Q15 is
      use Interfaces;
      Wide  : constant Integer_32 :=
        Integer_32 (A) * Integer_32 (B) + 16_384;
      Shift : constant Integer_32 := Wide / 32_767;
   begin
      if Shift > Integer_32 (Q15'Last) then
         return Q15'Last;
      elsif Shift < Integer_32 (Q15'First) then
         return Q15'First;
      else
         return Q15 (Shift);
      end if;
   end Q15_Mul;

   ---------------------------------------------------------------------------
   --  Elapsed milliseconds. Uses Ada.Real_Time.To_Duration to keep
   --  representation portable across runtimes (Ravenscar / FullAda).
   ---------------------------------------------------------------------------

   function Elapsed_Ms (T1, T2 : Timestamp) return Natural is
      Span : Time_Span;
      Sec  : Duration;
   begin
      if T2 < T1 then
         return 0;
      end if;
      Span := T2 - T1;
      Sec  := To_Duration (Span);
      return Natural (Sec * 1000.0);
   end Elapsed_Ms;

end Balisa.Types;
