pragma SPARK_Mode (Off);
--  Body uses Float for the square-root step. SPARK Silver level cannot
--  yet discharge sqrt; the spec stays in SPARK_Mode (On) and the body
--  is reviewed manually against the model in docs/CURVES.md.

with Ada.Numerics.Elementary_Functions;
use  Ada.Numerics.Elementary_Functions;

package body Balisa.Curves is

   ---------------------------------------------------------------------------
   --  Compute_Curves
   --
   --  Using a constant-deceleration model with brake build-up time T_be:
   --
   --       v_ebi(d) = sqrt( 2 * a_e * d ) - a_e * T_be
   --       v_sbi    = v_ebi + dV_SBI
   --       v_warn   = v_sbi + dV_warn
   --
   --  Gradient compensation: effective deceleration is reduced by g * sin(α)
   --  on a downhill, where α is approximated from the gradient in per mille:
   --
   --       a_eff = a - 9.81 * (gradient_pmil / 1000)
   --
   --  All speeds are returned in mm/s. The result is clamped at zero.
   ---------------------------------------------------------------------------

   procedure Compute_Curves
     (Model     : Brake_Model;
      D_To_Eoa  : Distance_Cm;
      V_Warning : out Speed_Mms;
      V_Sbi     : out Speed_Mms;
      V_Ebi     : out Speed_Mms)
   is
      D_M     : constant Float := Float (D_To_Eoa) / 100.0;
      A_E     : Float := Float (Model.A_Brake_Emerg) / 1000.0;   --  m/s^2
      T_Be    : constant Float := Float (Model.T_Brake_Build) / 1000.0;
      G_Comp  : constant Float := 9.81 * Float (Model.Gradient_Pmil) / 1000.0;
      V_E_Mps : Float;
      V_E, V_S, V_W : Speed_Mms;
   begin
      --  Effective deceleration with gradient. Downhill (negative gradient)
      --  reduces the available deceleration; uphill increases it.
      A_E := A_E - G_Comp;
      if A_E < 0.1 then
         A_E := 0.1;
      end if;

      if D_M <= 0.0 then
         V_Ebi     := 0;
         V_Sbi     := 0;
         V_Warning := 0;
         return;
      end if;

      V_E_Mps := Sqrt (2.0 * A_E * D_M) - A_E * T_Be;
      if V_E_Mps < 0.0 then
         V_E_Mps := 0.0;
      end if;

      V_E := To_Speed_Mms (V_E_Mps * 3.6);

      --  SBI sits *below* EBI by dV_SBI: a train hitting SBI gets the
      --  service brake before EBI would intervene. See §3.13.10.3.
      V_S := (if V_E > To_Speed_Mms (dV_SBI_Kmh)
              then V_E - To_Speed_Mms (dV_SBI_Kmh)
              else 0);
      V_W := (if V_S > To_Speed_Mms (dV_Warn_Kmh)
              then V_S - To_Speed_Mms (dV_Warn_Kmh)
              else 0);

      V_Ebi     := V_E;
      V_Sbi     := V_S;
      V_Warning := V_W;
   end Compute_Curves;

   ---------------------------------------------------------------------------
   --  Classify
   ---------------------------------------------------------------------------

   function Classify
     (V_Measured : Speed_Mms;
      V_Warning, V_Sbi, V_Ebi : Speed_Mms) return Curve_Hit is
   begin
      if V_Measured >= V_Ebi then
         return Emergency;
      elsif V_Measured >= V_Sbi then
         return Service;
      elsif V_Measured > V_Warning then
         return Warn;
      else
         return None;
      end if;
   end Classify;

end Balisa.Curves;
