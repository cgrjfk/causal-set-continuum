import Protocol

/-!
Violation 4: judge a configuration through `Protocol.verdict` using a
bare, unfrozen panel.

Expected: this file must FAIL to compile with a type mismatch:
`Screener.Causet.Panel` where `Protocol.FrozenThreshold` is expected.

Note: `Screener.Causet.panelPass` itself remains public screener API;
this test covers only the protocol entry point.
-/

def violation4 (p : Screener.Causet.Panel) (c : Screener.Causet) : Bool :=
  Protocol.verdict p c
