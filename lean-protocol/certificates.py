#!/usr/bin/env python3
"""External numeric certificates for the d_int window in Screener.lean.

The Lean file converts Python's window 3.1 <= d_int <= 4.9, via strict
antitonicity of mm_f(d) = Gamma(d+1) Gamma(d/2) / (2 Gamma(3d/2)), into
rational bounds on f_int = fIntNum/fIntDen with denominator 10^9:

    inner (sufficient): 46459297/10^9 <= f_int <= 210765845/10^9
    outer (necessary):  46459296/10^9 <= f_int <= 210765846/10^9

Gamma and the antitonicity of mm_f are NOT formalized in Lean; this script
is the external high-precision numeric certificate for those two facts.
It is numerical evidence, not a proof: mpmath values are computed at
80-digit working precision (cross-checked at 50 digits), and monotonicity
is checked by the sign of the analytic log-derivative
    (log mm_f)'(d) = psi(d+1) + psi(d/2)/2 - 3 psi(3d/2)/2
on finite grids plus finite differences.  A grid check does not prove
monotonicity between grid points.

The rational bounds are parsed out of Screener.lean (not hard-coded here),
so the certificate always refers to the bounds actually in the code.

Outputs certificates.json next to this script; prints a summary.
Exit code 0 iff every sandwich/direction check passes.
"""
import json
import os
import re
import sys

from mpmath import mp, mpf, gamma, digamma

HERE = os.path.dirname(os.path.abspath(__file__))
DPS_MAIN = 80
DPS_CHECK = 50


def parse_bounds():
    """Extract inner/outer rational bounds from Screener.lean definitions."""
    src = open(os.path.join(HERE, "Screener.lean")).read()

    def grab(name):
        m = re.search(r"def %s \(c : Causet\) : Bool :=(.*?)\n\n" % name,
                      src, re.S)
        if not m:
            raise RuntimeError(f"{name} definition not found in Screener.lean")
        body = m.group(1)
        lo = re.search(r"decide \((\d+) \* fIntDen c ≤ (\d+) \* fIntNum c\)",
                       body)
        hi = re.search(r"decide \((\d+) \* fIntNum c ≤ (\d+) \* fIntDen c\)",
                       body)
        if not lo or not hi:
            raise RuntimeError(f"could not parse bounds in {name}: {body!r}")
        lo_num, lo_den = int(lo.group(1)), int(lo.group(2))
        hi_den, hi_num = int(hi.group(1)), int(hi.group(2))
        if lo_den != hi_den:
            raise RuntimeError(f"{name}: denominators differ")
        return lo_num, hi_num, lo_den

    inner = grab("dIntWindowInner")
    outer = grab("dIntWindowOuter")
    if inner[2] != outer[2]:
        raise RuntimeError("inner/outer denominators differ")
    return inner, outer  # (lo_num, hi_num, den) each


def mm_f(d):
    return gamma(d + 1) * gamma(d / 2) / (2 * gamma(3 * d / 2))


def log_deriv(d):
    return digamma(d + 1) + digamma(d / 2) / 2 - 3 * digamma(3 * d / 2) / 2


def invert_mm_f(f, lo=mpf(1), hi=mpf(12), iters=300):
    """Bisection inverse of mm_f (assumes decreasing; numeric only)."""
    for _ in range(iters):
        mid = (lo + hi) / 2
        if mm_f(mid) > f:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def grid_deriv_check(d_lo, d_hi, step):
    n = int((d_hi - d_lo) / step + mpf("0.5"))
    vals = [log_deriv(d_lo + i * step) for i in range(n + 1)]
    diffs = [mm_f(d_lo + (i + 1) * step) - mm_f(d_lo + i * step)
             for i in range(n)]
    return dict(
        range=[str(d_lo), str(d_hi)], step=str(step), points=n + 1,
        log_deriv_max=str(max(vals)),  # least negative = closest to 0
        log_deriv_min=str(min(vals)),
        all_log_deriv_negative=bool(all(v < 0 for v in vals)),
        all_finite_differences_negative=bool(all(v < 0 for v in diffs)),
        max_finite_difference=str(max(diffs)))


def main():
    (in_lo, in_hi, den), (out_lo, out_hi, _) = parse_bounds()

    mp.dps = DPS_MAIN
    f_49 = mm_f(mpf("4.9"))   # lower f threshold (d_int <= 4.9)
    f_31 = mm_f(mpf("3.1"))   # upper f threshold (d_int >= 3.1)
    bounds = dict(
        inner_lo=mpf(in_lo) / den, inner_hi=mpf(in_hi) / den,
        outer_lo=mpf(out_lo) / den, outer_hi=mpf(out_hi) / den)
    margins = dict(
        # distance from true threshold to each sandwiching rational
        mm49_minus_outer_lo=f_49 - bounds["outer_lo"],
        inner_lo_minus_mm49=bounds["inner_lo"] - f_49,
        mm31_minus_inner_hi=f_31 - bounds["inner_hi"],
        outer_hi_minus_mm31=bounds["outer_hi"] - f_31)
    checks = dict(
        outer_lo_lt_mm49=bool(bounds["outer_lo"] < f_49),
        mm49_lt_inner_lo=bool(f_49 < bounds["inner_lo"]),
        inner_hi_lt_mm31=bool(bounds["inner_hi"] < f_31),
        mm31_lt_outer_hi=bool(f_31 < bounds["outer_hi"]),
        inner_inside_outer=bool(bounds["outer_lo"] < bounds["inner_lo"]
                                < bounds["inner_hi"] < bounds["outer_hi"]),
        # direction sanity: larger d -> smaller f, so the 4.9 threshold is
        # the lower f bound and the 3.1 threshold the upper f bound
        mm49_lt_mm31=bool(f_49 < f_31))
    band_lo = bounds["inner_lo"] - bounds["outer_lo"]
    band_hi = bounds["outer_hi"] - bounds["inner_hi"]
    # indeterminate band translated to d units (numeric bisection inverse)
    d_at_inner_lo = invert_mm_f(bounds["inner_lo"])
    d_at_outer_lo = invert_mm_f(bounds["outer_lo"])
    d_at_inner_hi = invert_mm_f(bounds["inner_hi"])
    d_at_outer_hi = invert_mm_f(bounds["outer_hi"])

    grid_wide = grid_deriv_check(mpf(1), mpf(12), mpf("0.01"))
    grid_window = grid_deriv_check(mpf("3.1"), mpf("4.9"), mpf("0.001"))
    endpoints = dict(mm_f_1=str(mm_f(mpf(1))), mm_f_12=str(mm_f(mpf(12))),
                     log_deriv_3p1=str(log_deriv(mpf("3.1"))),
                     log_deriv_4p9=str(log_deriv(mpf("4.9"))))

    # precision cross-check: recompute thresholds at lower precision
    mp.dps = DPS_CHECK
    f_49_lo_prec = mm_f(mpf("4.9"))
    f_31_lo_prec = mm_f(mpf("3.1"))
    mp.dps = DPS_MAIN
    agree_49 = abs(f_49 - f_49_lo_prec)
    agree_31 = abs(f_31 - f_31_lo_prec)

    result = dict(
        definition="mm_f(d) = Gamma(d+1)*Gamma(d/2)/(2*Gamma(3d/2))",
        status=("external numeric certificate (mpmath); numerical evidence, "
                "not a Lean proof -- Gamma/antitonicity not formalized"),
        mpmath=dict(working_dps=DPS_MAIN, crosscheck_dps=DPS_CHECK,
                    threshold_abs_diff_between_precisions=dict(
                        mm_f_4p9=str(agree_49), mm_f_3p1=str(agree_31))),
        thresholds=dict(mm_f_4p9=str(f_49), mm_f_3p1=str(f_31)),
        lean_bounds_parsed_from="Screener.lean dIntWindowInner/dIntWindowOuter",
        lean_bounds=dict(
            denominator=den,
            inner=dict(lo_num=in_lo, hi_num=in_hi,
                       lo=str(bounds["inner_lo"]), hi=str(bounds["inner_hi"])),
            outer=dict(lo_num=out_lo, hi_num=out_hi,
                       lo=str(bounds["outer_lo"]), hi=str(bounds["outer_hi"]))),
        sandwich_checks=checks,
        margins={k: str(v) for k, v in margins.items()},
        indeterminate_band=dict(
            f_width_at_lower_threshold=str(band_lo),
            f_width_at_upper_threshold=str(band_hi),
            inner_interval_width=str(bounds["inner_hi"] - bounds["inner_lo"]),
            outer_interval_width=str(bounds["outer_hi"] - bounds["outer_lo"]),
            d_at_inner_lo=str(d_at_inner_lo),
            d_at_outer_lo=str(d_at_outer_lo),
            d_width_at_4p9=str(d_at_outer_lo - d_at_inner_lo),
            d_at_inner_hi=str(d_at_inner_hi),
            d_at_outer_hi=str(d_at_outer_hi),
            d_width_at_3p1=str(d_at_inner_hi - d_at_outer_hi)),
        monotonicity_numerical_evidence=dict(
            method=("sign of analytic log-derivative psi(d+1)+psi(d/2)/2"
                    "-3psi(3d/2)/2 and of finite differences on grids; "
                    "grid evidence only, not a proof"),
            grid_1_to_12=grid_wide,
            grid_3p1_to_4p9=grid_window,
            endpoints=endpoints))
    # (written below, only after every check has passed)

    print(f"mpmath dps={DPS_MAIN} (cross-check dps={DPS_CHECK}, "
          f"threshold diffs {float(agree_49):.3e} / {float(agree_31):.3e})")
    print(f"mm_f(4.9) = {mp.nstr(f_49, 30)}")
    print(f"mm_f(3.1) = {mp.nstr(f_31, 30)}")
    print(f"inner [{in_lo}/{den}, {in_hi}/{den}]  "
          f"outer [{out_lo}/{den}, {out_hi}/{den}]")
    for k, v in margins.items():
        print(f"  margin {k} = {float(v):.6e}")
    print(f"band widths in f: {float(band_lo):.3e} / {float(band_hi):.3e}; "
          f"in d: {float(d_at_outer_lo - d_at_inner_lo):.3e} at 4.9, "
          f"{float(d_at_inner_hi - d_at_outer_hi):.3e} at 3.1")
    print(f"monotonicity grid [1,12] step 0.01: log-deriv max "
          f"{float(grid_wide['log_deriv_max']):.6f}, all negative "
          f"{grid_wide['all_log_deriv_negative']}, finite diffs all "
          f"negative {grid_wide['all_finite_differences_negative']}")
    print(f"monotonicity grid [3.1,4.9] step 0.001: log-deriv max "
          f"{float(grid_window['log_deriv_max']):.6f}, all negative "
          f"{grid_window['all_log_deriv_negative']}")
    ok = all(checks.values()) and \
        grid_wide["all_log_deriv_negative"] and \
        grid_wide["all_finite_differences_negative"] and \
        grid_window["all_log_deriv_negative"] and \
        grid_window["all_finite_differences_negative"]
    if not ok:
        # Decide before writing: a failed run must not overwrite the
        # previous (passing) certificate.
        print("CHECK FAILED: certificates.json left unchanged",
              file=sys.stderr)
        sys.exit(1)
    out_path = os.path.join(HERE, "certificates.json")
    tmp = f"{out_path}.tmp{os.getpid()}"
    try:
        with open(tmp, "w") as fh:
            json.dump(result, fh, indent=1)
        os.replace(tmp, out_path)  # atomic
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise
    print("OK: sandwich directions correct")
    sys.exit(0)


if __name__ == "__main__":
    main()
