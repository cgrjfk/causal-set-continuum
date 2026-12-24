import Protocol

/-!
Violation 3: construct a `FrozenThreshold` directly from a bare panel,
bypassing `freezeThreshold`.

Expected: this file must FAIL to compile because no public constructor
for `Protocol.FrozenThreshold` is exposed.

Note: freezing the same panel through a constant calibration procedure
is possible and is a disclosed semantic caveat, not this direct
constructor route.
-/

def violation3 (p : Screener.Causet.Panel) : Protocol.FrozenThreshold :=
  ⟨p⟩
