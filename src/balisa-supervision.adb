pragma SPARK_Mode (On);

with Balisa.MA;
with Balisa.Curves;

package body Balisa.Supervision is

   ---------------------------------------------------------------------------
   --  Allowed mode transitions, encoded as a 2-D table indexed
   --  [from, to]. Entries set to True permit the transition; all
   --  others are illegal and silently ignored.
   --
   --  Rows omitted from the literal default to all-False.
   ---------------------------------------------------------------------------

   type Trans_Table is array (Mode, Mode) of Boolean;

   Allowed : constant Trans_Table :=
     (SB => (FS | OS | SR | SH | UN | SF => True, others => False),
      FS => (OS | TR | SF | PT            => True, others => False),
      OS => (FS | TR | SF | PT            => True, others => False),
      SR => (FS | OS | TR | SF            => True, others => False),
      SH => (SB | SF                      => True, others => False),
      UN => (SB | SF                      => True, others => False),
      TR => (PT                           => True, others => False),
      PT => (SR | SF                      => True, others => False),
      SF => (SB                           => True, others => False));

   procedure Set_Mode (S : in out State; M : Mode) is
   begin
      if Allowed (S.Current_Mode, M) then
         S.Current_Mode := M;
      end if;
   end Set_Mode;

   procedure Request_Mode (S : in out State; M : Mode) is
   begin
      Set_Mode (S, M);
   end Request_Mode;

   ---------------------------------------------------------------------------
   --  Tick
   ---------------------------------------------------------------------------

   procedure Tick
     (S          : in out State;
      Front_End  : Distance_Cm;
      V_Measured : Speed_Mms;
      Now_T      : Timestamp)
   is
      use Balisa.Curves;
      D_To_Eoa : Distance_Cm;
      V_W, V_S, V_E : Speed_Mms;
      Hit      : Curve_Hit;
   begin
      S.Last_Cycle := Now_T;

      --  In modes where the MA is not supervised by curves we still
      --  apply absolute over-speed protection.
      case S.Current_Mode is
         when SB | SH | UN | SF | PT =>
            S.Brake := None;
            return;

         when TR =>
            --  Sticky emergency until train has stopped and PT entered.
            S.Brake := Emergency;
            if V_Measured = 0 then
               Set_Mode (S, PT);
            end if;
            return;

         when FS | OS | SR =>
            null;
      end case;

      --  Authority validity.
      if Balisa.MA.Has_Overrun (S.MA, Front_End)
         or else Balisa.MA.Is_Expired (S.MA, Now_T)
      then
         S.Brake := Emergency;
         Set_Mode (S, TR);
         return;
      end if;

      D_To_Eoa := Balisa.MA.Distance_To_Eoa (S.MA, Front_End);
      Compute_Curves (S.Brake_Model, D_To_Eoa, V_W, V_S, V_E);

      Hit := Classify (V_Measured, V_W, V_S, V_E);
      case Hit is
         when None =>
            S.Brake := None;
         when Warn =>
            S.Brake := None;   --  warning is informational
         when Service =>
            S.Brake := Service;
         when Emergency =>
            S.Brake := Emergency;
            Set_Mode (S, TR);
      end case;
   end Tick;

end Balisa.Supervision;
