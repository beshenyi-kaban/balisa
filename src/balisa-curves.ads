------------------------------------------------------------------------------
--  balisa.curves - Brake intervention curves.
--
--  ETCS supervises the train against four nested speed/distance curves
--  (SUBSET-026 §3.13):
--
--    EBD  - Emergency Brake Deceleration curve (worst-case capability).
--    EBI  - Emergency Brake Intervention curve = EBD shifted by safe time.
--    SBI  - Service Brake Intervention curve  = EBI - dV_sbi (typ. 7.5 km/h).
--    W    - Warning curve                     = SBI - dV_warn (typ. 5 km/h).
--    P    - Permitted speed                   = W   - dV_perm (typ. 5 km/h).
--
--  Given the remaining distance to EOA and the train's braking model, we
--  compute V_EBI, V_SBI and V_W. The supervision module compares the
--  measured speed against these and triggers the corresponding action.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Balisa.Types; use Balisa.Types;

package Balisa.Curves is

   --  Train braking model. Real EVCs use deceleration tables indexed by
   --  speed and gradient; for clarity we expose a constant deceleration
   --  with corrective coefficients K_v_int and K_r_int (SUBSET-026 §3.13.6).
   type Brake_Model is record
      A_Brake_Emerg : Accel_Mmss;     --  m_a_brake_emergency, mm/s^2
      A_Brake_Serv  : Accel_Mmss;     --  m_a_brake_service,   mm/s^2
      T_Brake_Build : Natural;        --  brake build-up time, ms
      Gradient_Pmil : Integer;        --  worst gradient, per mille (downhill = negative)
   end record;

   --  Tuning constants. Defaults from SUBSET-041 §A.3.
   dV_SBI_Kmh  : constant := 7.5;
   dV_Warn_Kmh : constant := 5.0;

   --  Compute the maximum speed permitted at distance D_To_Eoa from the
   --  EOA. Returns three speeds: warning, service brake intervention, and
   --  emergency brake intervention. All three are non-negative.
   procedure Compute_Curves
     (Model     : Brake_Model;
      D_To_Eoa  : Distance_Cm;
      V_Warning : out Speed_Mms;
      V_Sbi     : out Speed_Mms;
      V_Ebi     : out Speed_Mms);

   --  Convenience predicate: which curve, if any, is the measured speed
   --  exceeding?
   type Curve_Hit is (None, Warn, Service, Emergency);

   function Classify
     (V_Measured : Speed_Mms;
      V_Warning, V_Sbi, V_Ebi : Speed_Mms) return Curve_Hit;

end Balisa.Curves;
