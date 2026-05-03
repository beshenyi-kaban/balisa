pragma SPARK_Mode (On);

with Ada.Real_Time; use Ada.Real_Time;

package body Balisa.MA is

   ---------------------------------------------------------------------------
   --  Update
   --
   --  Validation order (SUBSET-026 §3.8):
   --    1.  New EOA must be at or beyond the front-end position.
   --    2.  New EOA must not be behind the current EOA unless the current
   --        MA has already expired or been revoked.
   --    3.  At most Max_Sections sections.
   ---------------------------------------------------------------------------

   procedure Update
     (Current      : in out MA_Record;
      New_MA       : MA_Record;
      Front_End_Cm : Distance_Cm;
      Now_T        : Timestamp;
      Accepted     : out Boolean) is
   begin
      Accepted := False;

      --  Rule 1: do not authorise into the past.
      if New_MA.Eoa < Front_End_Cm then
         return;
      end if;

      --  Rule 3: section count cap.
      if New_MA.Section_Count > Max_Sections then
         return;
      end if;

      --  Rule 2: shortening protection. If the current MA is still valid
      --  and the new EOA is strictly less than the current EOA, the RBC
      --  must follow the explicit shortening procedure (Packet 15) which
      --  this package does not implement; reject silently here.
      if Current.Valid
        and then not Is_Expired (Current, Now_T)
        and then New_MA.Eoa < Current.Eoa
      then
         return;
      end if;

      Current          := New_MA;
      Current.Issued   := Now_T;
      Current.Valid    := True;
      Accepted         := True;
   end Update;

   ---------------------------------------------------------------------------
   --  Has_Overrun: train front-end has passed the EOA.
   ---------------------------------------------------------------------------

   function Has_Overrun
     (M            : MA_Record;
      Front_End_Cm : Distance_Cm) return Boolean is
   begin
      if not M.Valid then
         return True;
      end if;
      return Front_End_Cm > M.Eoa;
   end Has_Overrun;

   ---------------------------------------------------------------------------
   --  Distance_To_Eoa
   ---------------------------------------------------------------------------

   function Distance_To_Eoa
     (M            : MA_Record;
      Front_End_Cm : Distance_Cm) return Distance_Cm is
   begin
      if not M.Valid or else Front_End_Cm >= M.Eoa then
         return 0;
      else
         return M.Eoa - Front_End_Cm;
      end if;
   end Distance_To_Eoa;

   ---------------------------------------------------------------------------
   --  Is_Expired
   ---------------------------------------------------------------------------

   function Is_Expired (M : MA_Record; Now_T : Timestamp) return Boolean is
   begin
      if not M.Valid then
         return True;
      end if;
      return Now_T > M.T_Ma_Expiry;
   end Is_Expired;

end Balisa.MA;
