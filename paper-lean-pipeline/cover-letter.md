Dear Editor,

I submit for consideration in *The European Physical Journal Plus* the
manuscript **"Machine-Checked Components of a Target-Blind Causal-Set
Research Pipeline: Protocol, Screener, and Sampler in Lean 4"** by Guorui
Chen (Independent Researcher, China; ORCID 0009-0009-8221-1963;
corresponding email hjk256379@gmail.com).

**What the manuscript does.** The contribution is not a theorem count: it
is formal verification applied to a live causal-set research pipeline,
where it found and corrected real errors in the author's own work, with an
explicit separation of mathematical proof, program checking, and empirical
evidence. Numerical searches for a manifoldlike phase in
causal set quantum gravity depend on three methodological components that are
usually enforced only by the researcher's discipline: the inference protocol
(calibrate before discovering, freeze thresholds before validating, never
tune on the held-out set), the Monte Carlo sampler, and the manifoldlikeness
screener. This manuscript formalizes all three components in Lean 4: protocol role separation
(calibration/discovery/held-out) as distinct opaque types with threshold
freezing whose only input type is a calibration set; the complete
transition matrix of an addable/remove-cover Metropolis–Hastings sampler,
with detailed balance and stationarity proved in both counting
conventions; and the manifoldlikeness screener in exact integer
arithmetic with mandatory finite interval dimension. The formalizations
contain no `sorry` and are verified by continuous integration from a
clean checkout. Six canonical direct protocol violations
fail to compile; an adversarial audit found, and the manuscript discloses, a
residual extraction route (explicit `delta` unfolding followed by `cases`),
so the guarantee is against direct typed routing and ordinary misuse, not a
determined downstream author. Formalization also caught a definitional
mismatch ($f_{\rm int}=0$ undefinedness) that numerical testing had missed;
after the fix, Lean and Python agree on 78 sampled configurations (78/78)
and on 101,659 exhaustively enumerated posets with $N\le7$ (0 mismatches),
and the production C transition matrix agrees entry by entry with exact
enumeration at $N\in\{3,\dots,7\}$ to $2.3\times10^{-16}$. The motivation is
disclosed in the manuscript: an earlier closure-add kernel in the author's
own programme violated detailed balance (stationary ordering fraction 0.752
against the exact 0.423 at $N=7$, $\beta=0$), and all dynamical results
obtained with it were withdrawn.

**Honest boundary, in one sentence.** The three components are proved
component-wise and machine-checked at their interfaces; no end-to-end
composition theorem, no production-code/RNG/floating-point correctness, no
honest-labelling or calibration-quality guarantee, and no physical
conclusion about continuum emergence is claimed.

**Overlap disclosure.** This manuscript merges two previously separate
manuscript drafts by the same author — one reporting the sampler proof
and one reporting the protocol and screener formalizations — and **replaces the earlier plan to submit them separately;
neither draft has been submitted to any journal, and no part of this
manuscript has been published or is under consideration elsewhere, so there
is no duplicate publication**. Two related manuscripts by the author should
be noted for transparency. (i) The physics programme that defines the
target-blind protocol is under review at *The European Physical Journal
Plus* (manuscript EPJP-D-26-09505); overlap with it is limited to shared
definitions, calibration conventions, and the disclosed history of the
withdrawn kernel. (ii) A third companion manuscript, "Screening Dynamics for a Manifold
Phase in Causal Sets: A Negative Result in the Naturally Labelled
Ensemble", reporting the execution of the protocol, has its submission
package prepared; it is not yet submitted, and no manuscript
number is claimed for it. The present manuscript's contribution —
the formalizations, the violation-rejection demonstration and its disclosed
limit, and the cross-implementation agreement results — is reported in
neither companion.

**Data and code.** All Lean code, agreement suites, and check scripts are
public in the repository github.com/cgrjfk/causal-set-continuum. The
checked code state (lean-kernel/, lean-protocol/ including the
violations regression runner) is pinned at commit
0a51350f387f84f72a643289502736f570a64982, whose Lean continuous-integration run passed,
verifying compilation, absence of `sorry`, axiom dependencies, and the
exhaustive $N\le7$ agreement check from a clean checkout. That pin
identifies the checked code and does not contain the final manuscript
source; the merged manuscript and figures are in paper-lean-pipeline/
at the repository head, and the accompanying submission files are
authoritative for the manuscript text. Use of AI
tools in preparing the work is disclosed in the manuscript's Statements and
Declarations; no AI tool is an author, and the author takes full
responsibility for the content.

I believe the manuscript fits the journal's emphasis on computational
methods, protocols, and reproducible validation, and that its
boundary-explicit style — stating exactly what is proved, what is checked,
and what remains the researcher's responsibility — will be useful to readers
running or refereeing discrete-ensemble Monte Carlo studies.

Thank you for your consideration.

Yours sincerely,

Guorui Chen
Independent Researcher, China
ORCID: 0009-0009-8221-1963
Email: hjk256379@gmail.com
