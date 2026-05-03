------------------------------------------------------------------------------
--  balisa.ma - Movement Authority store and validation.
--
--  A Movement Authority (MA) authorises the train to proceed up to the
--  End of Authority (EOA) and possibly beyond, into an overlap, at a
--  reduced supervised speed (V_LOA). The store keeps the *current* MA
--  and applies validation rules on each new MA received from the RBC
--  (Radio Block Centre):
--
--    * The new EOA shall not be behind the current front-end position.
--    * The new MA shall not shorten an existing MA before the train has
--      acknowledged the shortening (SUBSET-026 §3.8.5).
--    * The MA shall be tagged with a T_MAR / T_TIMEOUTRQST timer; on
--      expiry the MA collapses to the train's current position and
--      service brake is commanded.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Balisa.Types; use Balisa.Types;

package Balisa.MA is

   type MA_Section is record
      Length    : Distance_Cm;     --  L_SECTION
      V_Loa     : Speed_Mms;       --  V_LOA, 0 if no overlap
      T_Section : Natural;         --  T_SECTIONTIMER, ms; 0 = none
   end record;

   Max_Sections : constant := 10;
   type Section_Index is range 1 .. Max_Sections;
   type Section_Array is array (Section_Index range <>) of MA_Section;

   type MA_Record is record
      Eoa            : Distance_Cm;   --  absolute distance from LRBG
      Sections       : Section_Array (1 .. Max_Sections);
      Section_Count  : Natural;
      T_Ma_Expiry    : Timestamp;     --  wall-clock deadline
      Issued         : Timestamp;
      Valid          : Boolean := False;
   end record;

   --  Default invalid MA - causes immediate trip if applied.
   Null_MA : constant MA_Record :=
     (Eoa            => 0,
      Sections       => (others => (0, 0, 0)),
      Section_Count  => 0,
      T_Ma_Expiry    => Ada.Real_Time.Time_First,
      Issued         => Ada.Real_Time.Time_First,
      Valid          => False);

   --  Replace the current MA with New_MA. Returns True on acceptance,
   --  False if the new MA violates the shortening or position rule, in
   --  which case the existing MA is left untouched.
   procedure Update
     (Current      : in out MA_Record;
      New_MA       : MA_Record;
      Front_End_Cm : Distance_Cm;
      Now_T        : Timestamp;
      Accepted     : out Boolean);

   --  True iff Front_End is at or beyond the EOA (overshoot).
   --  Caller is expected to command emergency brake when this returns True.
   function Has_Overrun
     (M            : MA_Record;
      Front_End_Cm : Distance_Cm) return Boolean;

   --  Distance to End of Authority (clamped at 0 for overshoot).
   function Distance_To_Eoa
     (M            : MA_Record;
      Front_End_Cm : Distance_Cm) return Distance_Cm;

   --  Has the MA timer expired at Now_T?
   function Is_Expired (M : MA_Record; Now_T : Timestamp) return Boolean;

private
   --  No private state; pure data record.
end Balisa.MA;
