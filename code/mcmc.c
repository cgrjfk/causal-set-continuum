/* WITHDRAWN (2026-12-22 kernel correction): this is the original
 * closure-add / cover-remove kernel. It is irreversible and does NOT
 * satisfy detailed balance; do not use for production. Kept only to
 * reproduce withdrawn results. Corrected addable kernel:
 * ../fix-run/code/fix.c (--mode addable). See ../fix-run/fix-report.md.
 */
/* MCMC for naturally labeled posets, weight exp(+beta * S_BDG).
 * Moves: add a relation between a uniformly chosen incomparable pair (i<j)
 * with transitive closure, or remove a uniformly chosen cover relation.
 * Move type chosen with prob 1/2 each; Hastings q-ratio applied.
 * See ../protocol.md section 4.
 *
 * Usage:
 *   mcmc --n N --beta B --seed S --proposals P --burnin BURN
 *        --record-every R --init empty|chain --action 2|4
 *        --out series.csv [--snapshots snap.txt --snapshot-every SE]
 *   mcmc --selftest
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
static int links_list[MAXN * MAXN], incomp_list[MAXN * MAXN];
static int clinks_list[MAXN * MAXN], cincomp_list[MAXN * MAXN];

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
                      long *n_related, int *n_links, int *n_incomp,
                      int *links_out, int *incomp_out) {
    long Nk[4] = {0, 0, 0, 0};
    long rel = 0;
    int nl = 0, ni = 0;
    for (int i = 0; i < N; i++) {
        for (int j = i + 1; j < N; j++) {
            if (!getbit(fut, i, j)) {
                if (incomp_out) incomp_out[ni] = i * MAXN + j;
                ni++;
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
    *n_related = rel; *n_links = nl; *n_incomp = ni;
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
        double S = compute(FUT, PAST, cases[c].dim, &rel, &nl, &ni, NULL, NULL);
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
    double S = compute(FUT, PAST, 2, &rel, &nl, &ni, NULL, NULL);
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
    const char *init = "empty", *out_path = NULL, *snap_path = NULL;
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
        else if (!strcmp(argv[a], "--snapshots")) snap_path = need_value(argc, argv, &a);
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
    check_distinct_paths("--out", out_path, "--snapshots", snap_path);
    rng_seed(seed);
    init_state(init);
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

    long rel; int nl, ni;
    double S = compute(FUT, PAST, dim, &rel, &nl, &ni, links_list, incomp_list);
    long acc = 0, prop_add = 0, acc_add = 0, prop_rem = 0, acc_rem = 0;

    for (long step = 1; step <= proposals && !io_error; step++) {
        int do_add = rng_double() < 0.5;
        if (do_add && ni > 0) {
            prop_add++;
            int code = incomp_list[rng_below(ni)];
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
            long crel; int cnl, cni;
            double cS = compute(CFUT, CPAST, dim, &crel, &cnl, &cni, clinks_list, cincomp_list);
            double log_acc = beta * (cS - S) + log((double)ni) - log((double)cnl);
            if (log_uniform() < log_acc) {
                memcpy(FUT, CFUT, sizeof(FUT)); memcpy(PAST, CPAST, sizeof(PAST));
                memcpy(links_list, clinks_list, sizeof(int) * cnl);
                memcpy(incomp_list, cincomp_list, sizeof(int) * cni);
                S = cS; rel = crel; nl = cnl; ni = cni; acc++; acc_add++;
            }
        } else if (!do_add && nl > 0) {
            prop_rem++;
            int code = links_list[rng_below(nl)];
            int i = code / MAXN, j = code % MAXN;
            memcpy(CFUT, FUT, sizeof(FUT)); memcpy(CPAST, PAST, sizeof(PAST));
            clrbit(CFUT, i, j); clrbit(CPAST, j, i);
            long crel; int cnl, cni;
            double cS = compute(CFUT, CPAST, dim, &crel, &cnl, &cni, clinks_list, cincomp_list);
            double log_acc = beta * (cS - S) + log((double)nl) - log((double)cni);
            if (log_uniform() < log_acc) {
                memcpy(FUT, CFUT, sizeof(FUT)); memcpy(PAST, CPAST, sizeof(PAST));
                memcpy(links_list, clinks_list, sizeof(int) * cnl);
                memcpy(incomp_list, cincomp_list, sizeof(int) * cni);
                S = cS; rel = crel; nl = cnl; ni = cni; acc++; acc_rem++;
            }
        }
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
    if (io_error) { fprintf(stderr, "output write/close failed\n"); return 1; }
    fprintf(stderr, "done N=%d beta=%g init=%s acc=%ld/%ld finalS=%g rel=%ld\n",
            N, beta, init, acc, proposals, S, rel);
    return 0;
}
