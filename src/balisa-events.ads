------------------------------------------------------------------------------
--  balisa.events - JRU (Juridical Recorder Unit) event log.
--
--  Records vital events with monotonically increasing sequence numbers
--  and timestamps. Used by accident-investigation tooling and by the
--  EVC self-test on power-up.
--
--  PII handling: train-set IDs and driver IDs are redacted unless the
--  log is opened in "investigation" mode. Telegram payloads are stored
--  verbatim (they contain no PII).
------------------------------------------------------------------------------

pragma SPARK_Mode (Off);

with Balisa.Types; use Balisa.Types;

package Balisa.Events is

   type Event_Kind is
     (Balise_Pass, MA_Received, MA_Rejected, MA_Expired,
      Curve_Warn,  Curve_SBI,   Curve_EBI,
      Mode_Change, Brake_Cmd_Issued, Self_Test, Fault);

   type Event is record
      Seq       : U64;
      T_Stamp   : Timestamp;
      Kind      : Event_Kind;
      Detail    : String (1 .. 64);
      Detail_Len : Natural;
   end record;

   procedure Open  (Path : String; Investigation : Boolean := False);
   procedure Close;

   procedure Record_Event (Kind : Event_Kind; Detail : String);

   --  Number of events written since Open.
   function Count return U64;

end Balisa.Events;
