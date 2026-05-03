# balisa

A SPARK Ada 2014 onboard kernel library for ETCS Level 2 (European Train
Control System) supervision. `balisa` provides the deterministic core used by
an EVC (European Vital Computer) to:

- Decode and validate Eurobalise telegrams (long/short format, group linking).
- Maintain Movement Authority (MA) state and revoke on timeout/expiry.
- Compute Service Brake Intervention (SBI), Emergency Brake Intervention (EBI)
  and warning curves from braking model parameters.
- Fuse wheel-tachometer and Doppler-radar odometry into a confidence interval
  `[d_min, d_max]` of estimated front-end position.
- Run a hard-real-time supervision loop dispatched by `Ada.Real_Time` with a
  100 ms cycle and 20 ms watchdog.
- Emit JRU (Juridical Recorder Unit) events with monotonic sequence numbers.

The library targets SIL-4 (EN 50128) deployments and is intended to be
linked into an Ada/SPARK runtime (Ravenscar profile) on a vital computer
platform such as VxWorks Cert or PikeOS. It is **not** a complete EVC; it is a
reusable kernel of safety algorithms with provable contracts.

## Build

```
gprbuild -P balisa.gpr
```

## Layout

```
src/
  balisa.ads               -- root package, version, common exceptions
  balisa-types.ads/.adb    -- physical units, Q-format fixed-point
  balisa-balise.ads/.adb   -- Eurobalise telegram decode + CRC
  balisa-ma.ads/.adb       -- Movement Authority store and validation
  balisa-curves.ads/.adb   -- Brake intervention curves (EBI/SBI/W)
  balisa-odometry.ads/.adb -- wheel + radar fusion, slip detection
  balisa-supervision.ads/.adb -- supervision state machine (FS/OS/SR/SH/...)
  balisa-events.ads/.adb   -- JRU event log
config/
  brake_model.cfg          -- example braking model
docs/
  STATES.md                -- mode transitions reference
```

## Conformance

Algorithms follow the conventions of UNISIG SUBSET-026 (System Requirements
Specification) v3.6.0 and SUBSET-041 (Performance Requirements for
Interoperability). This library does not constitute a certification
artifact.

## Licence

Proprietary. Internal use only.
