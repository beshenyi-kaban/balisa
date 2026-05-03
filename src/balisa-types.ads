------------------------------------------------------------------------------
--  balisa.types - Physical units and Q-format fixed-point primitives.
--
--  Rationale:
--    *  All distances are expressed in centimetres internally to avoid
--       Float drift on long Movement Authorities (a TGV MA may exceed
--       400 km).
--    *  Speeds are stored in mm/s for the same reason; conversions to and
--       from km/h happen only at the API boundary.
--    *  Time stamps use Ada.Real_Time for monotonicity.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Ada.Real_Time;
with Interfaces;

package Balisa.Types is

   subtype U8  is Interfaces.Unsigned_8;
   type U8_Array_Type is array (Positive range <>) of U8;
   subtype U16 is Interfaces.Unsigned_16;
   subtype U32 is Interfaces.Unsigned_32;
   subtype U64 is Interfaces.Unsigned_64;

   --  Distance, centimetres. Range covers ~21 000 km, well above the
   --  longest conceivable MA on a continuous LZB/ETCS line.
   type Distance_Cm is range 0 .. 2 ** 31 - 1;

   --  Signed delta distance in centimetres. Used for relative offsets
   --  (e.g. balise location vs. front-end estimate).
   type Delta_Cm is range -(2 ** 30) .. 2 ** 30 - 1;

   --  Speed, millimetres per second. 600 km/h = 166_667 mm/s.
   type Speed_Mms is range 0 .. 200_000;

   --  Acceleration, millimetres per second squared. Service brake
   --  deceleration on a freight train is typically 400-700 mm/s^2.
   type Accel_Mmss is range -10_000 .. 10_000;

   --  Q15 signed fixed-point in [-1.0, 1.0). Used by the brake-curve
   --  interpolation tables to keep the SPARK proofs tractable.
   type Q15 is new Interfaces.Integer_16;
   Q15_One : constant Q15 := 32_767;

   --  Convenience converters. These are deliberately *not* inlined so
   --  that the proof obligations remain local to the body.
   function To_Speed_Mms (Kmh : Float) return Speed_Mms;
   function To_Kmh       (V   : Speed_Mms) return Float;

   function To_Distance_Cm (Metres : Float) return Distance_Cm;
   function To_Metres      (D : Distance_Cm) return Float;

   --  Q15 multiply with rounding-to-nearest. Saturates on overflow.
   function Q15_Mul (A, B : Q15) return Q15;

   --  Monotonic timestamp shorthand.
   subtype Timestamp is Ada.Real_Time.Time;
   function Now return Timestamp renames Ada.Real_Time.Clock;

   --  Elapsed milliseconds between two monotonic timestamps. Result is
   --  always non-negative; if T2 < T1 the function returns 0.
   function Elapsed_Ms (T1, T2 : Timestamp) return Natural;

end Balisa.Types;
