# Protocol direct-violation regression tests

This directory contains the six canonical direct violations of the
target-blind protocol interface described in the merged Lean pipeline
manuscript. Each `.lean` file imports `Protocol` and attempts one
direct-routing violation through the public API. Every file is expected
to **fail** to compile, for the specific type/interface reason stated in
its header.

| # | File | Attempted violation | Expected rejection |
|---|---|---|---|
| 1 | `01-freeze-from-heldout.lean` | Freeze thresholds from held-out data | `HeldOutSet` where `CalibrationSet` is expected |
| 2 | `02-freeze-from-discovery.lean` | Freeze thresholds from discovery data | `DiscoverySet` where `CalibrationSet` is expected |
| 3 | `03-construct-frozen-from-panel.lean` | Construct `FrozenThreshold` directly from a bare panel | No public constructor is exposed |
| 4 | `04-verdict-with-bare-panel.lean` | Call `Protocol.verdict` with a bare panel | `Panel` where `FrozenThreshold` is expected |
| 5 | `05-project-heldout-ensemble.lean` | Project `held.ensemble` and relabel it as calibration data | No public `ensemble` field |
| 6 | `06-extract-via-casesOn.lean` | Extract via `HeldOutSet.casesOn` | That constant does not exist at the public interface |

## Running

From the `lean-protocol/` directory (the parent of this directory),
with Lean 4.15.0 on `PATH`:

```sh
python3 violations/run_violations.py
```

The runner:

1. builds `Screener.lean` and `Protocol.lean` from source into a
   temporary directory, so stale `.olean` files cannot mask an
   interface change;
2. checks that the legal flow (declare calibration data, freeze a
   threshold, evaluate held-out data) still compiles and evaluates;
3. compiles each violation file and asserts that it fails with the
   intended error signature, not an import/syntax/missing-file error;
4. exits nonzero if any violation compiles or fails for the wrong
   reason.

Use `--lean /path/to/lean` or set `LEAN=/path/to/lean` if the Lean
executable is not on `PATH`.

## Scope

These are regression tests for direct typed routing through the public
API. They do not show that the protocol cannot be violated. In
particular, deliberate extraction by explicit `delta` unfolding
followed by `cases` remains possible and is disclosed in the
manuscript as reviewable but not prevented. Semantic bypasses also
remain: a constant/trivial calibration procedure can freeze an
arbitrary panel, oracle outputs can inform a later constant choice,
`Screener.Causet.panelPass` remains public outside the protocol entry
point, and honest `declare*` labelling is trusted.
