/* MCMC for naturally labeled posets, weight exp(+beta * S_BDG).
 * Kernel modes (--mode):
 *   addable (CORRECTED, use this): add a single relation chosen uniformly
 *     among addable pairs (incomparable i<j with past(i) subset of past(j)
 *     and future(j) subset of future(i)), or remove a uniformly chosen
 *     cover relation; Hastings ratios n_a/L' (add) and L/n_a' (remove).
 *     Satisfies detailed balance (verified by exact enumeration,
 *     N in {3,5,6,7}).
 *   orig (WITHDRAWN, do not use for production): add an incomparable pair
 *     with full transitive closure / remove one cover, count-ratio
 *     Hastings. Irreversible; detailed balance fails. Kept only to
 *     reproduce the withdrawn results.
 *   reject: closure-add proposals that would add >=2 relations are
 *     rejected; valid but mixes worse than addable at low beta.
 * Move type chosen with prob 1/2 each. Default mode is addable
 * (corrected); --mode orig reproduces the withdrawn kernel only.
 *
 * Usage:
 *   wl  --n 64 --beta 0 --mode addable --seed S --proposals P
 *       --record-every R --init empty|chain --action 2|4
 *       [--init-file init.txt] --wl --wl-lo LO --wl-hi HI
 *       --wl-width 32 --lnf0 0.01 --lnf-target 0.00001
 *       --logg-out logg.csv --out series.csv
 *       [--snapshots snap.txt --snapshot-every SE --burnin BURN]
 *   wl --selftest
 * Snapshot file: blocks "SNAP <proposal>" then N lines of hex future-bitsets
 * (word 0 first, bit j of word w = relation to element 64w+j).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>
#include <errno.h>
#include <limits.h>

#define MAXN 256
#define W 4

static int N;
static uint64_t FUT[MAXN][W], PAST[MAXN][W];
static uint64_t CFUT[MAXN][W], CPAST[MAXN][W];
static int links_list[MAXN * MAXN], incomp_list[MAXN * MAXN], addable_list[MAXN * MAXN];
static int clinks_list[MAXN * MAXN], cincomp_list[MAXN * MAXN], caddable_list[MAXN * MAXN];
static int MODE=2; /*0 orig 1 reject 2 addable (default)*/

/* splitmix64 + xoshiro256** */
static uint64_t rng_state[4];
static uint64_t splitmix64(uint64_t *x) {
    uint64_t z = (*x += 0x9e3779b97f4a7c15ULL);
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ULL;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebULL;
    return z ^ (z >> 31);
}
static inline uint64_t rotl(uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
static uint64_t rng_next(void) {
    uint64_t result = rotl(rng_state[1] * 5, 7) * 9;
    uint64_t t = rng_state[1] << 17;
    rng_state[2] ^= rng_state[0];
    rng_state[3] ^= rng_state[1];
    rng_state[1] ^= rng_state[2];
    rng_state[0] ^= rng_state[3];
    rng_state[2] ^= t;
    rng_state[3] = rotl(rng_state[3], 45);
    return result;
}
static void rng_seed(uint64_t seed) {
    uint64_t x = seed;
    for (int i = 0; i < 4; i++) rng_state[i] = splitmix64(&x);
}
static double rng_double(void) { return (rng_next() >> 11) * (1.0 / 9007199254740992.0); }
/* ---- CLI parsing helpers: every value is checked; bad input exits 2,
 * never segfaults (atoi/atof on a missing or garbage value did). ---- */
static const char *need_value(int argc, char **argv, int *a) {
    if (*a + 1 >= argc) {
        fprintf(stderr, "missing value for %s\n", argv[*a]);
        exit(2);
    }
    return argv[++(*a)];
}
static long parse_long(const char *arg, const char *s) {
    char *end; errno = 0;
    long v = strtol(s, &end, 10);
    if (errno || end == s || *end) {
        fprintf(stderr, "invalid integer for %s: %s\n", arg, s); exit(2);
    }
    return v;
}
static double parse_double(const char *arg, const char *s) {
    char *end; errno = 0;
    double v = strtod(s, &end);
    if (errno || end == s || *end || !isfinite(v)) {
        fprintf(stderr, "invalid finite number for %s: %s\n", arg, s);
        exit(2);
    }
    return v;
}
static uint64_t parse_seed(const char *arg, const char *s) {
    char *end; errno = 0;
    if (s[0] == '-') { fprintf(stderr, "invalid seed for %s: %s\n", arg, s); exit(2); }
    uint64_t v = strtoull(s, &end, 10);
    if (errno || end == s || *end) {
        fprintf(stderr, "invalid seed for %s: %s\n", arg, s); exit(2);
    }
    return v;
}
static int same_path(const char *a, const char *b) {
    if (!a || !b) return 0;
    while (a[0] == '.' && a[1] == '/') a += 2;
    while (b[0] == '.' && b[1] == '/') b += 2;
    if (!strcmp(a, b)) return 1;
    char *ra = realpath(a, NULL), *rb = realpath(b, NULL);
    int same = ra && rb && !strcmp(ra, rb);
    free(ra); free(rb);
    return same;
}
static void check_distinct_paths(const char *a_name, const char *a,
                                 const char *b_name, const char *b) {
    if (same_path(a, b)) {
        fprintf(stderr, "%s and %s must not be the same path (%s)\n",
                a_name, b_name, a);
        exit(2);
    }
}
/* log of a uniform in (0,1]: rng_double() is [0,1), so log1p(-u) is
 * finite (log(0) = -inf would auto-accept). */
static double log_uniform(void) { return log1p(-rng_double()); }

static int rng_below(int n) { /* Lemire */
    uint64_t x = rng_next();
    __uint128_t m = (__uint128_t)x * (uint64_t)n;
    uint64_t l = (uint64_t)m;
    if (l < (uint64_t)n) {
        uint64_t t = (uint64_t)(-n) % (uint64_t)n;
        while (l < t) { x = rng_next(); m = (__uint128_t)x * (uint64_t)n; l = (uint64_t)m; }
    }
    return (int)(m >> 64);
}

static inline int getbit(uint64_t M[MAXN][W], int i, int j) {
    return (M[i][j >> 6] >> (j & 63)) & 1ULL;
}
static inline void setbit(uint64_t M[MAXN][W], int i, int j) { M[i][j >> 6] |= 1ULL << (j & 63); }
static inline void clrbit(uint64_t M[MAXN][W], int i, int j) { M[i][j >> 6] &= ~(1ULL << (j & 63)); }

/* Compute action, related count, link list, incomparable list for a state.
 * Returns action; fills counts via pointers. Lists may be NULL. */
static double compute(uint64_t fut[MAXN][W], uint64_t past[MAXN][W], int dim,
                      long *n_related, int *n_links, int *n_incomp, int *n_addable,
                      int *links_out, int *incomp_out, int *addable_out) {
    long Nk[4] = {0, 0, 0, 0};
    long rel = 0;
    int nl = 0, ni = 0, na = 0;
    for (int i = 0; i < N; i++) {
        for (int j = i + 1; j < N; j++) {
            if (!getbit(fut, i, j)) {
                if (incomp_out) incomp_out[ni] = i * MAXN + j;
                ni++;
                int addable=1;
                for(int w=0;w<W;w++){ if(past[i][w] & ~past[j][w]){addable=0;break;} if(fut[j][w] & ~fut[i][w]){addable=0;break;} }
                if(addable){ if(addable_out) addable_out[na]=i*MAXN+j; na++; }
                continue;
            }
            rel++;
            /* interior count = popcount(future_i & past_j), early exit >3 */
            int cnt = 0;
            for (int w = 0; w < W && cnt <= 3; w++)
                cnt += __builtin_popcountll(fut[i][w] & past[j][w]);
            if (cnt <= 3) Nk[cnt]++;
            if (cnt == 0) {
                if (links_out) links_out[nl] = i * MAXN + j;
                nl++;
            }
        }
    }
    *n_related = rel; *n_links = nl; *n_incomp = ni; if(n_addable)*n_addable=na;
    if (dim == 2) return (double)N - 2.0 * Nk[0] + 4.0 * Nk[1] - 2.0 * Nk[2];
    else return (double)N - Nk[0] + 9.0 * Nk[1] - 16.0 * Nk[2] + 8.0 * Nk[3];
}

static int height_of(uint64_t fut[MAXN][W]) {
    int rank[MAXN];
    int h = 0;
    for (int j = 0; j < N; j++) {
        int r = 1;
        for (int i = 0; i < j; i++)
            if (getbit(fut, i, j) && rank[i] + 1 > r) r = rank[i] + 1;
        rank[j] = r;
        if (r > h) h = r;
    }
    return h;
}

static void init_state(const char *init) {
    memset(FUT, 0, sizeof(FUT)); memset(PAST, 0, sizeof(PAST));
    if (strcmp(init, "chain") == 0) {
        for (int i = 0; i < N; i++)
            for (int j = i + 1; j < N; j++) { setbit(FUT, i, j); setbit(PAST, j, i); }
    } else if (strcmp(init, "empty") != 0) {
        fprintf(stderr, "unknown init %s\n", init); exit(2);
    }
}

static int selftest(void) {
    int fails = 0;
    struct { const char *name; int n; const char *init; int dim; double expect; } cases[] = {
        {"chain50 S2", 50, "chain", 2, 50}, {"empty50 S2", 50, "empty", 2, 50},
        {"chain50 S4", 50, "chain", 4, 49}, {"empty50 S4", 50, "empty", 4, 50},
    };
    for (unsigned c = 0; c < sizeof(cases) / sizeof(cases[0]); c++) {
        N = cases[c].n; init_state(cases[c].init);
        long rel; int nl, ni;
        double S = compute(FUT, PAST, cases[c].dim, &rel, &nl, &ni, NULL, NULL, NULL, NULL);
        int ok = (S == cases[c].expect);
        printf("%s %s: S=%g expect %g rel=%ld links=%d incomp=%d\n",
               ok ? "PASS" : "FAIL", cases[c].name, S, cases[c].expect, rel, nl, ni);
        if (!ok) fails++;
    }
    /* 2-layer complete bipartite, n=10 per layer: S2 = 20 - 2*100 = -180 */
    N = 20; memset(FUT, 0, sizeof(FUT)); memset(PAST, 0, sizeof(PAST));
    for (int i = 0; i < 10; i++)
        for (int j = 10; j < 20; j++) { setbit(FUT, i, j); setbit(PAST, j, i); }
    long rel; int nl, ni;
    double S = compute(FUT, PAST, 2, &rel, &nl, &ni, NULL, NULL, NULL, NULL);
    int ok = (S == -180 && rel == 100 && nl == 100 && ni == 90);
    printf("%s 2-layer S2: S=%g rel=%ld links=%d incomp=%d\n",
           ok ? "PASS" : "FAIL", S, rel, nl, ni);
    if (!ok) fails++;
    printf("%d failures\n", fails);
    return fails ? 1 : 0;
}

int main(int argc, char **argv) {
    double beta = 0; uint64_t seed = 1;
    long proposals = 1000, burnin = 0, record_every = 100, snapshot_every = 0;
    int dim = 2;
    const char *init = "empty", *out_path = NULL, *snap_path = NULL, *init_file=NULL, *logg_path=NULL; double lnf_target=0, wl_width=32;
    int wl=0; double wl_lo=-256, wl_hi=1408, lnf0=1.0;
    N = 64;
    for (int a = 1; a < argc; a++) {
        if (!strcmp(argv[a], "--selftest")) {
            if (argc != 2) { fprintf(stderr, "--selftest takes no other args\n"); return 2; }
            return selftest();
        }
        else if (!strcmp(argv[a], "--n")) N = (int)parse_long("--n", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--beta")) beta = parse_double("--beta", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--seed")) seed = parse_seed("--seed", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--proposals")) proposals = parse_long("--proposals", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--burnin")) burnin = parse_long("--burnin", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--record-every")) record_every = parse_long("--record-every", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--snapshot-every")) snapshot_every = parse_long("--snapshot-every", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--init")) init = need_value(argc, argv, &a);
        else if (!strcmp(argv[a], "--action")) dim = (int)parse_long("--action", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--out")) out_path = need_value(argc, argv, &a);
        else if (!strcmp(argv[a], "--mode")) { const char *m = need_value(argc, argv, &a);
            if (!strcmp(m, "addable")) MODE = 2;
            else if (!strcmp(m, "reject")) MODE = 1;
            else if (!strcmp(m, "orig")) MODE = 0;
            else { fprintf(stderr, "unknown mode %s (addable|reject|orig)\n", m); return 2; } }
        else if (!strcmp(argv[a], "--wl")) wl = 1;
        else if (!strcmp(argv[a], "--wl-lo")) wl_lo = parse_double("--wl-lo", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--wl-hi")) wl_hi = parse_double("--wl-hi", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--lnf0")) lnf0 = parse_double("--lnf0", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--snapshots")) snap_path = need_value(argc, argv, &a);
        else if (!strcmp(argv[a], "--init-file")) init_file = need_value(argc, argv, &a);
        else if (!strcmp(argv[a], "--logg-out")) logg_path = need_value(argc, argv, &a);
        else if (!strcmp(argv[a], "--lnf-target")) lnf_target = parse_double("--lnf-target", need_value(argc, argv, &a));
        else if (!strcmp(argv[a], "--wl-width")) wl_width = parse_double("--wl-width", need_value(argc, argv, &a));
        else { fprintf(stderr, "unknown arg %s\n", argv[a]); return 2; }
    }
    if (N < 2 || N > MAXN) { fprintf(stderr, "N out of range [2,%d]\n", MAXN); return 2; }
    if (dim != 2 && dim != 4) { fprintf(stderr, "--action must be 2 or 4\n"); return 2; }
    if (proposals < 0) { fprintf(stderr, "--proposals must be >= 0\n"); return 2; }
    if (burnin < 0 || burnin > proposals) { fprintf(stderr, "--burnin must be in [0, proposals]\n"); return 2; }
    if (record_every <= 0) { fprintf(stderr, "--record-every must be > 0\n"); return 2; }
    if (snapshot_every < 0) { fprintf(stderr, "--snapshot-every must be >= 0\n"); return 2; }
    if (strcmp(init, "empty") && strcmp(init, "chain")) {
        fprintf(stderr, "--init must be empty|chain\n"); return 2;
    }
    if (!(wl_width > 0)) { fprintf(stderr, "--wl-width must be > 0\n"); return 2; }
    if (wl) {
        if (!(wl_lo < wl_hi)) { fprintf(stderr, "--wl-lo must be < --wl-hi\n"); return 2; }
        if (wl_width > wl_hi - wl_lo) {
            fprintf(stderr, "--wl-width wider than WL window\n"); return 2;
        }
        if ((wl_hi - wl_lo) / wl_width > 256) {
            fprintf(stderr, "WL window needs more than 256 bins at width %g\n",
                    wl_width);
            return 2;
        }
        if (!(lnf0 > 0)) { fprintf(stderr, "--lnf0 must be > 0\n"); return 2; }
        if (lnf_target < 0) { fprintf(stderr, "--lnf-target must be >= 0\n"); return 2; }
    }
    check_distinct_paths("--out", out_path, "--snapshots", snap_path);
    check_distinct_paths("--out", out_path, "--logg-out", logg_path);
    check_distinct_paths("--snapshots", snap_path, "--logg-out", logg_path);
    check_distinct_paths("--init-file", init_file, "--out", out_path);
    check_distinct_paths("--init-file", init_file, "--snapshots", snap_path);
    check_distinct_paths("--init-file", init_file, "--logg-out", logg_path);
    rng_seed(seed);
    init_state(init);
    if (init_file) {
        FILE *f = fopen(init_file, "r");
        if (!f) { fprintf(stderr, "cannot open init file %s\n", init_file); return 2; }
        char line[4096];
        memset(FUT, 0, sizeof(FUT)); memset(PAST, 0, sizeof(PAST));
        /* Strict format: optional "SNAP <step>" header lines, then N
         * rows of exactly W*16=64 hex chars (future bitsets).  Anything
         * else is an error, not silently skipped/short-read. */
        int got = 0, bad = 0;
        while (got < N && fgets(line, sizeof(line), f)) {
            int L = (int)strlen(line);
            while (L > 0 && (line[L-1] == '\n' || line[L-1] == '\r'))
                line[--L] = 0;
            if (!strncmp(line, "SNAP ", 5)) continue;
            if (L != W * 16) { bad = 1; break; }
            for (int k = 0; k < L; k++) {
                char c = line[k];
                if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') ||
                      (c >= 'A' && c <= 'F'))) { bad = 1; break; }
            }
            if (bad) break;
            for (int w = 0; w < W; w++) {
                char tmp[17]; memcpy(tmp, line + 16 * w, 16); tmp[16] = 0;
                FUT[got][w] = strtoull(tmp, NULL, 16);
            }
            got++;
        }
        if (fclose(f) != 0) bad = 1;
        if (bad) {
            fprintf(stderr, "init file %s: malformed row (want %d hex chars)\n",
                    init_file, W * 16);
            return 2;
        }
        if (got < N) {
            fprintf(stderr, "init file short: %d of %d rows\n", got, N);
            return 2;
        }
        /* naturally labelled + transitive, no bits at/above N */
        for (int i = 0; i < N; i++) {
            for (int j = 0; j < MAXN; j++) {
                if (!getbit(FUT, i, j)) continue;
                if (j >= N || j <= i) {
                    fprintf(stderr, "init file: relation %d->%d not naturally labelled\n", i, j);
                    return 2;
                }
                for (int w = 0; w < W; w++)
                    if (FUT[j][w] & ~FUT[i][w]) {
                        fprintf(stderr, "init file: not transitive (%d->%d)\n", i, j);
                        return 2;
                    }
            }
        }
        for (int i = 0; i < N; i++)
            for (int j = 0; j < N; j++)
                if (getbit(FUT, i, j)) PAST[j][i >> 6] |= 1ULL << (i & 63);
    }
    long rel; int nl, ni, na;
    double S = compute(FUT, PAST, dim, &rel, &nl, &ni, &na, links_list, incomp_list, addable_list);
    if (wl && (S < wl_lo || S >= wl_hi)) {
        fprintf(stderr, "initial S=%g outside WL window [%g,%g)\n", S, wl_lo, wl_hi);
        return 2;
    }
    FILE *out = out_path ? fopen(out_path, "w") : stdout;
    if (!out) { fprintf(stderr, "cannot open --out %s\n", out_path); return 2; }
    FILE *snap = snap_path ? fopen(snap_path, "w") : NULL;
    if (snap_path && !snap) {
        fprintf(stderr, "cannot open --snapshots %s\n", snap_path);
        if (out != stdout) fclose(out);
        return 2;
    }
    int io_error = 0;
    if (fprintf(out, "proposal,action,action_density,ordering_fraction,n_related,n_links,height,accepted_cum,proposed_add,accepted_add,proposed_remove,accepted_remove\n") < 0)
        io_error = 1;
    long acc = 0, prop_add = 0, acc_add = 0, prop_rem = 0, acc_rem = 0;
    /* WL state: bins width32 S in [-256,1408) */
    static double logg[256]; static long hist[256]; static int visited[256]; static double binsum[256]; static long bincnt[256]; long round_trips=0; int rt_state=0;
    double lnf=lnf0; long wl_rounds=0, first_flat=-1;
    #define BIN(x) ((int)(((x)-wl_lo)/wl_width))

    for (long step = 1; step <= proposals && !io_error; step++) {
        int do_add = rng_double() < 0.5;
        if (do_add && (MODE==2?na:ni) > 0) {
            prop_add++;
            int code = (MODE==2?addable_list[rng_below(na)]:incomp_list[rng_below(ni)]);
            int i = code / MAXN, j = code % MAXN;
            memcpy(CFUT, FUT, sizeof(FUT)); memcpy(CPAST, PAST, sizeof(PAST));
            /* A = past(i) U {i}; B = future(j) U {j}; add A x B */
            uint64_t A[W], B[W];
            for (int w = 0; w < W; w++) { A[w] = CPAST[i][w]; B[w] = CFUT[j][w]; }
            A[i >> 6] |= 1ULL << (i & 63);
            B[j >> 6] |= 1ULL << (j & 63);
            for (int a = 0; a < N; a++) if ((A[a >> 6] >> (a & 63)) & 1ULL)
                for (int w = 0; w < W; w++) CFUT[a][w] |= B[w];
            for (int b = 0; b < N; b++) if ((B[b >> 6] >> (b & 63)) & 1ULL)
                for (int w = 0; w < W; w++) CPAST[b][w] |= A[w];
            long crel; int cnl, cni, cna;
            double cS = compute(CFUT, CPAST, dim, &crel, &cnl, &cni, &cna, clinks_list, cincomp_list, caddable_list);
            double log_acc = beta * (cS - S) + log((double)(MODE==2?na:ni)) - log((double)cnl);
            if(MODE==1 && crel-rel>1) log_acc=-1e100;
            if(wl){ int bS=BIN(S), bc=BIN(cS); if(cS<wl_lo||cS>=wl_hi||bS<0||bS>=256||bc<0||bc>=256) log_acc=-1e100; else log_acc += logg[bS]-logg[bc]; }
            if (log_uniform() < log_acc) {
                memcpy(FUT, CFUT, sizeof(FUT)); memcpy(PAST, CPAST, sizeof(PAST));
                memcpy(links_list, clinks_list, sizeof(int) * cnl);
                memcpy(incomp_list, cincomp_list, sizeof(int) * cni);
                memcpy(addable_list, caddable_list, sizeof(int) * cna);
                S = cS; rel = crel; nl = cnl; ni = cni; na = cna; acc++; acc_add++;
            }
        } else if (!do_add && nl > 0) {
            prop_rem++;
            int code = links_list[rng_below(nl)];
            int i = code / MAXN, j = code % MAXN;
            memcpy(CFUT, FUT, sizeof(FUT)); memcpy(CPAST, PAST, sizeof(PAST));
            clrbit(CFUT, i, j); clrbit(CPAST, j, i);
            long crel; int cnl, cni, cna;
            double cS = compute(CFUT, CPAST, dim, &crel, &cnl, &cni, &cna, clinks_list, cincomp_list, caddable_list);
            double log_acc = beta * (cS - S) + log((double)nl) - log((double)(MODE==2?cna:cni));
            if(wl){ int bS=BIN(S), bc=BIN(cS); if(cS<wl_lo||cS>=wl_hi||bS<0||bS>=256||bc<0||bc>=256) log_acc=-1e100; else log_acc += logg[bS]-logg[bc]; }
            if (log_uniform() < log_acc) {
                memcpy(FUT, CFUT, sizeof(FUT)); memcpy(PAST, CPAST, sizeof(PAST));
                memcpy(links_list, clinks_list, sizeof(int) * cnl);
                memcpy(incomp_list, cincomp_list, sizeof(int) * cni);
                memcpy(addable_list, caddable_list, sizeof(int) * cna);
                S = cS; rel = crel; nl = cnl; ni = cni; na = cna; acc++; acc_rem++;
            }
        }
        if(wl){
            int b=BIN(S); if(b>=0&&b<256){ if(!visited[b]){visited[b]=1; /* init logg to neighbor mean of visited */ double sm=0;int ct=0; for(int q=0;q<256;q++) if(visited[q]&&q!=b){sm+=logg[q];ct++;} if(ct)logg[b]=sm/ct; } logg[b]+=lnf; hist[b]++; binsum[b]+=S; bincnt[b]++; }
            if(step%10000==0){
                int lo=256,hi=-1; for(int q=0;q<256;q++) if(visited[q]){if(q<lo)lo=q; if(q>hi)hi=q;}
                if(hi>lo){ long mn=hist[lo],sm=0; for(int q=lo;q<=hi;q++){sm+=hist[q]; if(hist[q]<mn)mn=hist[q];}
                    double mean=(double)sm/(hi-lo+1);
                    if(mn>=0.8*mean){ wl_rounds++; if(first_flat<0)first_flat=step; lnf/=2; memset(hist,0,sizeof(hist));
                        double mg=0;int ct=0; for(int q=0;q<256;q++)if(visited[q]){mg+=logg[q];ct++;} mg/=ct; for(int q=0;q<256;q++)logg[q]-=mg;
                        fprintf(stderr,"WL flat round %ld step %ld lnf %g visited_bins %d..%d\n",wl_rounds,step,lnf,lo,hi); } }
            }
        }
        if(wl){ if(S<=wl_lo+4*wl_width){ if(rt_state==2)round_trips++; rt_state=1;} else if(S>=wl_hi-4*wl_width){ if(rt_state==1)rt_state=2; }
          if(lnf_target>0 && lnf<lnf_target){ fprintf(stderr,"WL reached lnf target at step %ld\n",step); proposals=step; break; } }
        if (step % record_every == 0 || step == proposals) {
            double f = 2.0 * rel / ((double)N * (N - 1));
            if (fprintf(out, "%ld,%.6f,%.8f,%.8f,%ld,%d,%d,%ld,%ld,%ld,%ld,%ld\n",
                        step, S, S / N, f, rel, nl, height_of(FUT),
                        acc, prop_add, acc_add, prop_rem, acc_rem) < 0)
                io_error = 1;
        }
        if (snap && snapshot_every > 0 && step > burnin && step % snapshot_every == 0) {
            if (fprintf(snap, "SNAP %ld\n", step) < 0) io_error = 1;
            for (int i = 0; i < N && !io_error; i++) {
                for (int w = 0; w < W; w++)
                    if (fprintf(snap, "%016llx", (unsigned long long)FUT[i][w]) < 0)
                        io_error = 1;
                if (fprintf(snap, "\n") < 0) io_error = 1;
            }
        }
    }
    if (out != stdout && fclose(out) != 0) io_error = 1;
    if (snap && fclose(snap) != 0) io_error = 1;
    if (logg_path) {
        FILE *g = fopen(logg_path, "w");
        if (!g) {
            fprintf(stderr, "cannot open --logg-out %s\n", logg_path);
            return 2;
        }
        if (fprintf(g, "bin_lo,bin_hi,logg,visited,mean_S,count\n") < 0)
            io_error = 1;
        int nb = (int)((wl_hi - wl_lo) / wl_width);
        if (nb > 256) nb = 256;
        for (int q = 0; q < nb; q++)
            if (fprintf(g, "%g,%g,%.10f,%d,%.4f,%ld\n",
                        wl_lo + q * wl_width, wl_lo + (q + 1) * wl_width,
                        logg[q], visited[q],
                        bincnt[q] ? binsum[q] / bincnt[q] : 0, bincnt[q]) < 0)
                io_error = 1;
        if (fclose(g) != 0) io_error = 1;
    }
    if (io_error) { fprintf(stderr, "output write/close failed\n"); return 1; }
    fprintf(stderr, "wl_round_trips=%ld\n",round_trips);
    fprintf(stderr, "done N=%d beta=%g init=%s mode=%d wl=%d acc=%ld/%ld finalS=%g rel=%ld wl_rounds=%ld first_flat=%ld lnf=%g\n",
            N, beta, init, MODE, wl, acc, proposals, S, rel, wl_rounds, first_flat, lnf);
    return 0;
}
