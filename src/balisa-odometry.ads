------------------------------------------------------------------------------
--  balisa.odometry - Wheel/radar fusion and confidence interval.
--
--  The on-board odometry produces a position estimate together with an
--  asymmetric confidence interval [d_min, d_max]. Two sources are fused:
--
--    * Wheel tachometer (TIWH): high resolution, but biased by slip
--      (under-reads in traction, over-reads in braking).
--    * Doppler radar (TIRADAR): unbiased on average, but noisier and
--      degrades in rain or snow.
--
--  Fusion: weighted average where weights are inversely proportional to
--  per-source variance. The confidence interval grows with the integrated
--  uncertainty since the last balise reset.
------------------------------------------------------------------------------

pragma SPARK_Mode (On);

with Balisa.Types; use Balisa.Types;

package Balisa.Odometry is

   type Sensor_Sample is record
      Pulses    : U32;            --  raw pulses (wheel) or doppler counts
      T_Stamp   : Timestamp;
      Valid     : Boolean;
   end record;

   type Estimate is record
      D_Best    : Distance_Cm;     --  fused best estimate
      D_Min     : Distance_Cm;     --  lower confidence bound
      D_Max     : Distance_Cm;     --  upper confidence bound
      V_Best    : Speed_Mms;
   end record;

   --  Fixed calibration constants (loaded from M_TRAINPARAM packet).
   type Calibration is record
      Wheel_Cm_Per_Pulse  : Q15;   --  Q15 in metres - tied to wheel diameter
      Radar_Cm_Per_Pulse  : Q15;
      Slip_Variance_Pmil  : Natural;  --  per-mille variance allowance
   end record;

   procedure Reset (S : out Estimate);

   --  Integrate one cycle's worth of samples. Distance accumulates; the
   --  confidence window grows by Slip_Variance_Pmil per integrated metre.
   procedure Step
     (S      : in out Estimate;
      Wheel  : Sensor_Sample;
      Radar  : Sensor_Sample;
      Cal    : Calibration;
      Dt_Ms  : Positive);

   --  Snap the estimate to a balise pass. Resets the confidence interval
   --  to +/- the balise location accuracy and adjusts D_Best by the
   --  measured offset between expected and actual balise position.
   procedure Snap_To_Balise
     (S            : in out Estimate;
      Balise_Pos   : Distance_Cm;
      Locacc_Cm    : Distance_Cm);

end Balisa.Odometry;
