import Protocol

/-!
Violation 2: tune/freeze thresholds directly from discovery data.

Expected: this file must FAIL to compile with a type mismatch:
`Protocol.DiscoverySet` where `Protocol.CalibrationSet` is expected.
-/

def violation2 (dis : Protocol.DiscoverySet) : Protocol.FrozenThreshold :=
  Protocol.freezeThreshold dis Protocol.exampleCalibrate
