------------------------------------------------------------------------------
--  balisa.supervision - Top-level supervision state machine.
--
--  Mode codes (subset of SUBSET-026 §4.4):
--
--     FS  Full Supervision
--     OS  On Sight
--     SR  Staff Responsible
--     SH  Shunting
--     UN  Unfitted
--     SB  Stand By
--     TR  Trip
--     PT  Post Trip
--     SF  System Failure
--
--  This package owns the supervision cycle: it consumes the latest
--  Movement Authority, brake curves and odometry estimate, and emits
--  brake commands plus mode transitions.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Balisa.Types;     use Balisa.Types;
with Balisa.MA;
with Balisa.Curves;

package Balisa.Supervision is

   type Mode is (FS, OS, SR, SH, UN, SB, TR, PT, SF);

   type Brake_Cmd is (None, Service, Emergency);

   type State is record
      Current_Mode : Mode := SB;
      Brake        : Brake_Cmd := None;
      MA           : Balisa.MA.MA_Record := Balisa.MA.Null_MA;
      Brake_Model  : Balisa.Curves.Brake_Model;
      Last_Cycle   : Timestamp;
   end record;

   --  Tick the supervisor by one cycle.
   procedure Tick
     (S          : in out State;
      Front_End  : Distance_Cm;
      V_Measured : Speed_Mms;
      Now_T      : Timestamp);

   --  Force a mode transition (driver desk request, e.g. SR ack).
   procedure Request_Mode (S : in out State; M : Mode);

end Balisa.Supervision;
