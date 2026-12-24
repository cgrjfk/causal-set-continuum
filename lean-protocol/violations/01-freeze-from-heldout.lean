import Protocol

/-!
Violation 1: tune/freeze thresholds directly from held-out data.

Expected: this file must FAIL to compile with a type mismatch:
`Protocol.HeldOutSet` where `Protocol.CalibrationSet` is expected.
-/

def violation1 (held : Protocol.HeldOutSet) : Protocol.FrozenThreshold :=
  Protocol.freezeThreshold held Protocol.exampleCalibrate
