#!/usr/bin/env python3
"""Regression runner for the six canonical Protocol direct violations.

Run from the repository's ``lean-protocol/`` directory:

    python3 violations/run_violations.py

The runner builds ``Screener.lean`` and ``Protocol.lean`` into a
temporary directory, checks that a legal calibration -> freeze ->
held-out evaluation flow still compiles, and then asserts that each
violation file fails for its intended type/interface reason (not for an
import, syntax, or missing-file error).

These tests cover direct typed routing through the public API only.
They do not claim that deliberate extraction by explicit ``delta``
unfolding followed by ``cases`` is rejected; that residual route is
disclosed in the manuscript as reviewable but not prevented.
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


EXPECTED: dict[str, list[str]] = {
    "01-freeze-from-heldout.lean": [
        r"application type mismatch",
        r"Protocol\.HeldOutSet",
        r"expected to have type\s+Protocol\.CalibrationSet",
    ],
    "02-freeze-from-discovery.lean": [
        r"application type mismatch",
        r"Protocol\.DiscoverySet",
        r"expected to have type\s+Protocol\.CalibrationSet",
    ],
    "03-construct-frozen-from-panel.lean": [
        r"invalid constructor",
        r"Protocol\.FrozenThreshold",
    ],
    "04-verdict-with-bare-panel.lean": [
        r"application type mismatch",
        r"Screener\.Causet\.Panel",
        r"expected to have type\s+Protocol\.FrozenThreshold",
    ],
    "05-project-heldout-ensemble.lean": [
        r"invalid field 'ensemble'",
        r"Protocol\.HeldOutSet\.ensemble",
    ],
    "06-extract-via-casesOn.lean": [
        r"unknown constant 'Protocol\.HeldOutSet\.casesOn'",
    ],
}

# Failures with any of these signatures would mean the test broke for an
# unrelated reason (bad checkout, missing toolchain artefacts, syntax
# drift), even if Lean happened to exit nonzero.
UNRELATED_ERROR_PATTERNS = [
    r"unknown package",
    r"invalid import",
    r"failed to load",
    r"no such file",
    r"file not found",
    r"unexpected token",
    r"unexpected end of input",
]

LEGAL_FLOW = """\
import Protocol

#eval (Protocol.evaluate Protocol.exampleHeldOut
  Protocol.exampleThreshold Protocol.exampleHeldOut_weight_pos).num
#eval (Protocol.evaluate Protocol.exampleHeldOut
  Protocol.exampleThreshold Protocol.exampleHeldOut_weight_pos).den

example :
    (Protocol.evaluate Protocol.exampleHeldOut
      Protocol.exampleThreshold
      Protocol.exampleHeldOut_weight_pos).num = 0 := by
  decide
"""


# Legal flow must evaluate to f_cont = 0/5 (see Protocol.lean example:
# both toy configurations are rejected, weights 2+3).  Compiling is not
# enough; the printed #eval values are checked.
LEGAL_FLOW_EXPECTED = ["0", "5"]


def run(cmd: list[str], *, cwd: Path, env: dict[str, str],
        timeout: float) -> subprocess.CompletedProcess[str]:
    try:
        return subprocess.run(
            cmd,
            cwd=cwd,
            env=env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            check=False,
            timeout=timeout,
        )
    except subprocess.TimeoutExpired as exc:
        out = exc.output.decode() if isinstance(exc.output, bytes) \
            else (exc.output or "")
        return subprocess.CompletedProcess(
            cmd, returncode=124,
            stdout=out + f"\nTIMEOUT after {timeout}s: {' '.join(cmd)}\n")


def first_error_line(output: str) -> str:
    for line in output.splitlines():
        if "error:" in line:
            return line.strip()
    lines = [line.strip() for line in output.splitlines() if line.strip()]
    return lines[0] if lines else "(no output)"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=Path,
        default=None,
        help="lean-protocol directory (default: parent of this script's directory)",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=float(os.environ.get("LEAN_TIMEOUT", "600")),
        help="per-invocation Lean timeout in seconds (default: 600)",
    )
    parser.add_argument(
        "--lean",
        default=os.environ.get("LEAN", "lean"),
        help="Lean executable (default: $LEAN or 'lean' on PATH)",
    )
    args = parser.parse_args()

    violations_dir = Path(__file__).resolve().parent
    root = (args.root or violations_dir.parent).resolve()
    lean = shutil.which(args.lean) or args.lean

    for required in ("Screener.lean", "Protocol.lean"):
        if not (root / required).is_file():
            print(f"FAIL setup: {root / required} not found", file=sys.stderr)
            print("Run from lean-protocol/ or pass --root <lean-protocol>.", file=sys.stderr)
            return 2

    missing = [name for name in EXPECTED if not (violations_dir / name).is_file()]
    if missing:
        print(f"FAIL setup: missing violation files: {', '.join(missing)}", file=sys.stderr)
        return 2

    failures: list[str] = []

    with tempfile.TemporaryDirectory(prefix="protocol-violations-") as tmp_name:
        tmp = Path(tmp_name)
        env = os.environ.copy()
        env["LEAN_PATH"] = str(tmp)

        # Build the two modules from source so stale .olean files in the
        # checkout cannot mask an interface change.
        for module in ("Screener", "Protocol"):
            result = run(
                [lean, "-o", str(tmp / f"{module}.olean"), f"{module}.lean"],
                cwd=root,
                env=env,
                timeout=args.timeout,
            )
            if result.returncode != 0:
                print(f"FAIL build {module}.lean")
                print(result.stdout)
                return 1
            print(f"PASS build {module}.lean")

        legal_path = tmp / "LegalFlow.lean"
        legal_path.write_text(LEGAL_FLOW, encoding="utf-8")
        legal = run([lean, str(legal_path)], cwd=root, env=env,
                    timeout=args.timeout)
        if legal.returncode != 0:
            failures.append("legal flow failed to compile")
            print("FAIL legal flow")
            print(legal.stdout)
        elif legal.stdout.split() != LEGAL_FLOW_EXPECTED:
            failures.append(
                f"legal flow values {legal.stdout.split()} != "
                f"expected {LEGAL_FLOW_EXPECTED} (f_cont = 0/5)")
            print(f"FAIL legal flow values: got "
                  f"{legal.stdout.split()}, expected {LEGAL_FLOW_EXPECTED}")
            print(legal.stdout)
        else:
            print(f"PASS legal flow (output: {' '.join(legal.stdout.split())})")

        for filename, patterns in EXPECTED.items():
            path = violations_dir / filename
            result = run([lean, str(path)], cwd=root, env=env,
                         timeout=args.timeout)
            output = result.stdout

            if result.returncode == 0:
                failures.append(f"{filename} unexpectedly compiled")
                print(f"FAIL {filename}: unexpectedly compiled")
                continue

            unrelated = [
                pattern
                for pattern in UNRELATED_ERROR_PATTERNS
                if re.search(pattern, output, flags=re.IGNORECASE)
            ]
            if unrelated:
                failures.append(f"{filename} failed for an unrelated reason: {unrelated}")
                print(f"FAIL {filename}: unrelated error signature {unrelated}")
                print(output)
                continue

            missing_patterns = [
                pattern
                for pattern in patterns
                if not re.search(pattern, output, flags=re.DOTALL)
            ]
            if missing_patterns:
                failures.append(f"{filename} error did not match {missing_patterns}")
                print(f"FAIL {filename}: expected error patterns not found: {missing_patterns}")
                print(output)
                continue

            print(f"PASS {filename}: rejected as expected")
            print(f"     {first_error_line(output)}")

    if failures:
        print("\nViolations regression FAILED:", file=sys.stderr)
        for failure in failures:
            print(f"  - {failure}", file=sys.stderr)
        return 1

    print("\nAll six direct violations rejected for the intended reasons; legal flow compiles.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
