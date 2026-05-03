------------------------------------------------------------------------------
--  balisa - ETCS Level 2 onboard supervision kernel
--  Root package. All vital subsystems live as child units.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

package Balisa is

   Version_Major : constant := 1;
   Version_Minor : constant := 4;
   Version_Patch : constant := 0;

   --  Raised when a vital invariant is detected at run-time. SPARK proofs
   --  discharge all such cases statically; should this exception ever
   --  propagate, the EVC must trigger an emergency brake application.
   Vital_Violation : exception;

   --  Raised by the balise decoder for malformed or CRC-failing telegrams.
   Telegram_Error  : exception;

   --  Cycle period of the supervision loop in milliseconds. SUBSET-041
   --  requires the safety reaction time to be no greater than 250 ms; with
   --  a 100 ms cycle we have two cycles of margin for command propagation.
   Cycle_Period_Ms : constant := 100;

end Balisa;
