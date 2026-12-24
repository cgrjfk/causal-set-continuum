import Protocol

/-!
Violation 6: extract the held-out ensemble through a named structure
eliminator. This is the regression test for the adversarial-audit
finding that forced the private-implementation plus irreducible-alias
encoding.

Expected: this file must FAIL to compile because
`Protocol.HeldOutSet.casesOn` does not exist at the public interface.

Scope note: this does not claim that deliberate extraction by explicit
`delta` unfolding followed by `cases` is rejected; that residual route
is disclosed in the manuscript as reviewable but not prevented.
-/

def violation6 (held : Protocol.HeldOutSet) :
    List (Screener.Causet × Nat) :=
  Protocol.HeldOutSet.casesOn held (fun e => e)
