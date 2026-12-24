import Protocol

/-!
Violation 5: read the held-out configurations back out by field
projection and relabel them as calibration data.

Expected: this file must FAIL to compile because `ensemble` is not a
public field of `Protocol.HeldOutSet`.
-/

def violation5 (held : Protocol.HeldOutSet) : Protocol.CalibrationSet :=
  Protocol.declareCalibration (held.ensemble.map Prod.fst)
