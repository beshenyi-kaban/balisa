pragma SPARK_Mode (Off);

with Interfaces; use Interfaces;

package body Balisa.Odometry is

   --  Pulse counter wrap detection. Wheel TIWH is a 16-bit hardware
   --  counter on the redundant odometry board; we sign-extend deltas
   --  modulo 2**16 so that a wrap during one cycle reads as a small
   --  positive delta instead of a near-MAX negative one.
   function Pulse_Delta (Curr, Prev : U32) return U32 is
   begin
      return (Curr - Prev) and 16#FFFF#;
   end Pulse_Delta;

   ---------------------------------------------------------------------------
   --  Reset
   ---------------------------------------------------------------------------

   procedure Reset (S : out Estimate) is
   begin
      S := (D_Best => 0, D_Min => 0, D_Max => 0, V_Best => 0);
   end Reset;

   ---------------------------------------------------------------------------
   --  Step
   --
   --  Variance-weighted fusion. With variances σ_w² and σ_r²:
   --
   --        d = (d_w / σ_w² + d_r / σ_r²) / (1 / σ_w² + 1 / σ_r²)
   --
   --  Here we take σ_w² constant (calibrated) and σ_r² scaled by the
   --  inverse of the radar pulse rate (radar degrades at low speed).
   ---------------------------------------------------------------------------

   procedure Step
     (S      : in out Estimate;
      Wheel  : Sensor_Sample;
      Radar  : Sensor_Sample;
      Cal    : Calibration;
      Dt_Ms  : Positive)
   is
      --  Internal pulse-history is captured by the caller; the deltas
      --  here are the raw `Pulses` fields, already differenced upstream.
      D_Wheel_Cm : constant Distance_Cm :=
        Distance_Cm (Wheel.Pulses) * Distance_Cm (Cal.Wheel_Cm_Per_Pulse);
      D_Radar_Cm : constant Distance_Cm :=
        Distance_Cm (Radar.Pulses) * Distance_Cm (Cal.Radar_Cm_Per_Pulse);

      --  Inverse-variance weights. Wheel weight is fixed at 0.6, radar
      --  weight at 0.4 if both sensors are valid; otherwise the valid
      --  one takes 1.0.
      W_Wheel : Float;
      W_Radar : Float;

      D_Fused_Cm : Distance_Cm;
      Slip_Cm    : Distance_Cm;
   begin
      if Wheel.Valid and Radar.Valid then
         W_Wheel := 0.6;
         W_Radar := 0.5;
      elsif Wheel.Valid then
         W_Wheel := 1.0;
         W_Radar := 0.0;
      elsif Radar.Valid then
         W_Wheel := 0.0;
         W_Radar := 1.0;
      else
         --  No valid sensor: hold position, expand interval.
         S.D_Max := S.D_Max + Distance_Cm (Dt_Ms);
         return;
      end if;

      D_Fused_Cm := Distance_Cm
        (W_Wheel * Float (D_Wheel_Cm) + W_Radar * Float (D_Radar_Cm));
      S.D_Best := S.D_Best + D_Fused_Cm;

      --  Confidence window: slip uncertainty over the integrated path.
      Slip_Cm := (D_Fused_Cm * Distance_Cm (Cal.Slip_Variance_Pmil)) / 1000;
      S.D_Min := S.D_Min + D_Fused_Cm - Slip_Cm;
      S.D_Max := S.D_Max + D_Fused_Cm + Slip_Cm;

      --  Speed: distance over interval, converted to mm/s.
      S.V_Best := Speed_Mms ((Natural (D_Fused_Cm) * 10_000) / Dt_Ms);
   end Step;

   ---------------------------------------------------------------------------
   --  Snap_To_Balise
   --
   --  Re-anchor the estimate. The confidence interval shrinks back to
   --  +/- the balise location accuracy.
   ---------------------------------------------------------------------------

   procedure Snap_To_Balise
     (S            : in out Estimate;
      Balise_Pos   : Distance_Cm;
      Locacc_Cm    : Distance_Cm) is
   begin
      S.D_Best := Balise_Pos;
      S.D_Min  := Balise_Pos - Locacc_Cm;
      S.D_Max  := Balise_Pos + Locacc_Cm;
   end Snap_To_Balise;

end Balisa.Odometry;
