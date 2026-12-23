/* WITHDRAWN (2026-12-22 kernel correction): within-replica moves use
 * the original irreversible closure-add kernel (../../code/mcmc.c);
 * all parallel-tempering conclusions from this code are withdrawn.
 * Do not use for production. Corrected addable kernel:
 * ../../fix-run/code/fix.c (--mode addable).
 */
/* Parallel tempering (replica exchange) for naturally labeled posets,
 * weight exp(+beta * S_BDG^(2)) per replica slot.
 *
 * Within-replica moves are IDENTICAL to ../../code/mcmc.c (protocol.md sec.4):
 * add relation between uniformly chosen incomparable pair (i<j) with transitive
 * closure, or remove uniformly chosen cover relation; move type prob 1/2 each;
 * proposal-count Hastings correction.
 *
 * Replica exchange: slots have fixed betas b_0<...<b_{R-1}. Every --swap-every
 * proposals per replica, adjacent pairs (alternating parity) propose swapping
 * configurations; accept with min(1, exp((b_i-b_j)*(S_j-S_i)))  [j=i+1],
 * which satisfies detailed balance for the product measure.
 * Walker labels travel with configurations; round trips counted as
 * bottom->top->bottom or top->bottom->top traversals of a label.
 *
 * Usage:
 *   pt --n N --betas 0,0.05,... --seed S --proposals P --burnin B
 *      --swap-every K --record-every R --init empty|chain
 *      --out series.csv --swaps swaps.csv
 *      [--snapshots snap.txt --snapshot-every SE --snapshot-betas 0,0.2,...]
 * proposals/burnin/record/snapshot counts are PER REPLICA.
 * Series CSV: one row per (record, slot).
 * Snapshot file: blocks "SNAP <proposal> <beta>" then N hex lines (as mcmc.c).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

#define MAXN 256
#define W 4
#define MAXR 256

static int N;
static int Wact; /* active bitset words = ceil(N/64) */
typedef struct {
    uint64_t fut[MAXN][W], past[MAXN][W];
    int links[MAXN * MAXN], incomp[MAXN * MAXN];
    long rel; int nl, ni;
    double S;
    int label;
    long acc, prop_add, acc_add, prop_rem, acc_rem;
} Replica;
static Replica rep_storage[MAXR];
static Replica *rep[MAXR];
static uint64_t CFUT[MAXN][W], CPAST[MAXN][W];
static int clinks[MAXN * MAXN], cincomp[MAXN * MAXN];
static double betas[MAXR];
static int R;

/* RNG: splitmix64 + xoshiro256** (same as mcmc.c) */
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
    rng_state[2] ^= rng_state[0]; rng_state[3] ^= rng_state[1];
    rng_state[1] ^= rng_state[2]; rng_state[0] ^= rng_state[3];
    rng_state[2] ^= t; rng_state[3] = rotl(rng_state[3], 45);
    return result;
}
static void rng_seed(uint64_t seed) {
    uint64_t x = seed;
    for (int i = 0; i < 4; i++) rng_state[i] = splitmix64(&x);
}
static double rng_double(void) { return (rng_next() >> 11) * (1.0 / 9007199254740992.0); }
static int rng_below(int n) {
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

/* 2D BDG action etc. (identical to mcmc.c compute with dim=2) */
static double compute(uint64_t fut[MAXN][W], uint64_t past[MAXN][W],
                      long *n_related, int *n_links, int *n_incomp,
                      int *links_out, int *incomp_out) {
    long Nk[3] = {0, 0, 0};
    long rel = 0; int nl = 0, ni = 0;
    for (int i = 0; i < N; i++) {
        for (int j = i + 1; j < N; j++) {
            if (!getbit(fut, i, j)) {
                if (incomp_out) incomp_out[ni] = i * MAXN + j;
                ni++; continue;
            }
            rel++;
            int cnt = 0;
            for (int w = 0; w < Wact && cnt <= 3; w++)
                cnt += __builtin_popcountll(fut[i][w] & past[j][w]);
            if (cnt <= 2) Nk[cnt]++;
            if (cnt == 0) { if (links_out) links_out[nl] = i * MAXN + j; nl++; }
        }
    }
    *n_related = rel; *n_links = nl; *n_incomp = ni;
    return (double)N - 2.0 * Nk[0] + 4.0 * Nk[1] - 2.0 * Nk[2];
}

static int height_of(uint64_t fut[MAXN][W]) {
    int rank[MAXN]; int h = 0;
    for (int j = 0; j < N; j++) {
        int r = 1;
        for (int i = 0; i < j; i++)
            if (getbit(fut, i, j) && rank[i] + 1 > r) r = rank[i] + 1;
        rank[j] = r; if (r > h) h = r;
    }
    return h;
}

static void init_replica(Replica *rp, const char *init, int label) {
    memset(rp->fut, 0, sizeof(rp->fut)); memset(rp->past, 0, sizeof(rp->past));
    if (strcmp(init, "chain") == 0) {
        for (int i = 0; i < N; i++)
            for (int j = i + 1; j < N; j++) { setbit(rp->fut, i, j); setbit(rp->past, j, i); }
    } else if (strcmp(init, "empty") != 0) {
        fprintf(stderr, "unknown init %s\n", init); exit(2);
    }
    rp->label = label;
    rp->acc = rp->prop_add = rp->acc_add = rp->prop_rem = rp->acc_rem = 0;
    rp->S = compute(rp->fut, rp->past, &rp->rel, &rp->nl, &rp->ni, rp->links, rp->incomp);
}

/* one within-replica proposal at slot beta (identical kernel to mcmc.c) */
static void step_replica(Replica *rp, double beta) {
    int do_add = rng_double() < 0.5;
    if (do_add && rp->ni > 0) {
        rp->prop_add++;
        int code = rp->incomp[rng_below(rp->ni)];
        int i = code / MAXN, j = code % MAXN;
        for (int r2 = 0; r2 < N; r2++) { memcpy(CFUT[r2], rp->fut[r2], Wact * 8); memcpy(CPAST[r2], rp->past[r2], Wact * 8); }
        uint64_t A[W], B[W];
        for (int w = 0; w < Wact; w++) { A[w] = CPAST[i][w]; B[w] = CFUT[j][w]; }
        A[i >> 6] |= 1ULL << (i & 63); B[j >> 6] |= 1ULL << (j & 63);
        for (int a = 0; a < N; a++) if ((A[a >> 6] >> (a & 63)) & 1ULL)
            for (int w = 0; w < Wact; w++) CFUT[a][w] |= B[w];
        for (int b = 0; b < N; b++) if ((B[b >> 6] >> (b & 63)) & 1ULL)
            for (int w = 0; w < Wact; w++) CPAST[b][w] |= A[w];
        long crel; int cnl, cni;
        double cS = compute(CFUT, CPAST, &crel, &cnl, &cni, clinks, cincomp);
        double log_acc = beta * (cS - rp->S) + log((double)rp->ni) - log((double)cnl);
        if (log(rng_double()) < log_acc) {
            for (int r2 = 0; r2 < N; r2++) { memcpy(rp->fut[r2], CFUT[r2], Wact * 8); memcpy(rp->past[r2], CPAST[r2], Wact * 8); }
            memcpy(rp->links, clinks, sizeof(int) * cnl);
            memcpy(rp->incomp, cincomp, sizeof(int) * cni);
            rp->S = cS; rp->rel = crel; rp->nl = cnl; rp->ni = cni;
            rp->acc++; rp->acc_add++;
        }
    } else if (!do_add && rp->nl > 0) {
        rp->prop_rem++;
        int code = rp->links[rng_below(rp->nl)];
        int i = code / MAXN, j = code % MAXN;
        for (int r2 = 0; r2 < N; r2++) { memcpy(CFUT[r2], rp->fut[r2], Wact * 8); memcpy(CPAST[r2], rp->past[r2], Wact * 8); }
        clrbit(CFUT, i, j); clrbit(CPAST, j, i);
        long crel; int cnl, cni;
        double cS = compute(CFUT, CPAST, &crel, &cnl, &cni, clinks, cincomp);
        double log_acc = beta * (cS - rp->S) + log((double)rp->nl) - log((double)cni);
        if (log(rng_double()) < log_acc) {
            for (int r2 = 0; r2 < N; r2++) { memcpy(rp->fut[r2], CFUT[r2], Wact * 8); memcpy(rp->past[r2], CPAST[r2], Wact * 8); }
            memcpy(rp->links, clinks, sizeof(int) * cnl);
            memcpy(rp->incomp, cincomp, sizeof(int) * cni);
            rp->S = cS; rp->rel = crel; rp->nl = cnl; rp->ni = cni;
            rp->acc++; rp->acc_rem++;
        }
    }
}

static int parse_doubles(const char *s, double *out, int maxn) {
    int n = 0; const char *p = s;
    while (*p && n < maxn) {
        char *end; out[n++] = strtod(p, &end);
        if (end == p) break;
        p = (*end == ',') ? end + 1 : end;
    }
    return n;
}

int main(int argc, char **argv) {
    uint64_t seed = 1;
    long proposals = 1000, burnin = 0, record_every = 500, snapshot_every = 0;
    long swap_every = 100;
    const char *init = "empty", *out_path = NULL, *swap_path = NULL, *snap_path = NULL;
    double snap_betas[MAXR]; int n_snap_betas = 0;
    N = 64; R = 0;
    for (int a = 1; a < argc; a++) {
        if (!strcmp(argv[a], "--n")) N = atoi(argv[++a]);
        else if (!strcmp(argv[a], "--betas")) R = parse_doubles(argv[++a], betas, MAXR);
        else if (!strcmp(argv[a], "--seed")) seed = strtoull(argv[++a], NULL, 10);
        else if (!strcmp(argv[a], "--proposals")) proposals = atol(argv[++a]);
        else if (!strcmp(argv[a], "--burnin")) burnin = atol(argv[++a]);
        else if (!strcmp(argv[a], "--record-every")) record_every = atol(argv[++a]);
        else if (!strcmp(argv[a], "--swap-every")) swap_every = atol(argv[++a]);
        else if (!strcmp(argv[a], "--snapshot-every")) snapshot_every = atol(argv[++a]);
        else if (!strcmp(argv[a], "--snapshot-betas")) n_snap_betas = parse_doubles(argv[++a], snap_betas, MAXR);
        else if (!strcmp(argv[a], "--init")) init = argv[++a];
        else if (!strcmp(argv[a], "--out")) out_path = argv[++a];
        else if (!strcmp(argv[a], "--swaps")) swap_path = argv[++a];
        else if (!strcmp(argv[a], "--snapshots")) snap_path = argv[++a];
        else { fprintf(stderr, "unknown arg %s\n", argv[a]); return 2; }
    }
    if (N < 2 || N > MAXN || R < 2) { fprintf(stderr, "bad N/R\n"); return 2; }
    Wact = (N + 63) / 64;
    for (int i = 1; i < R; i++)
        if (!(betas[i] > betas[i - 1])) { fprintf(stderr, "betas not increasing\n"); return 2; }
    rng_seed(seed);
    for (int i = 0; i < R; i++) { rep[i] = &rep_storage[i]; init_replica(rep[i], init, i); }
    FILE *out = out_path ? fopen(out_path, "w") : stdout;
    FILE *snap = snap_path ? fopen(snap_path, "w") : NULL;
    if (!out || (snap_path && !snap)) { fprintf(stderr, "cannot open output\n"); return 2; }
    fprintf(out, "proposal,slot,beta,label,action,action_density,ordering_fraction,n_related,n_links,height,accepted_cum\n");

    long swap_att[MAXR] = {0}, swap_acc[MAXR] = {0};
    long swap_att_post[MAXR] = {0}, swap_acc_post[MAXR] = {0};
    /* round-trip tracking per label: last extreme visited (-1 bottom, +1 top,
       0 none) and whether a one-way traversal is in progress */
    int last_extreme[MAXR], traversals[MAXR] = {0}, round_trips[MAXR] = {0};
    for (int i = 0; i < R; i++) last_extreme[i] = (i == 0) ? -1 : (i == R - 1) ? 1 : 0;
    /* label -> current slot, updated after swaps via scan (R small) */

    long done = 0; int parity = 0;
    while (done < proposals) {
        long block = swap_every;
        if (done + block > proposals) block = proposals - done;
        for (int i = 0; i < R; i++)
            for (long k = 0; k < block; k++) step_replica(rep[i], betas[i]);
        done += block;
        /* replica exchange, alternating parity */
        if (done < proposals) {
            for (int i = parity; i + 1 < R; i += 2) {
                swap_att[i]++;
                if (done > burnin) swap_att_post[i]++;
                double log_acc = (betas[i] - betas[i + 1]) * (rep[i + 1]->S - rep[i]->S);
                if (log(rng_double()) < log_acc) {
                    Replica *tmp = rep[i]; rep[i] = rep[i + 1]; rep[i + 1] = tmp;
                    swap_acc[i]++;
                    if (done > burnin) swap_acc_post[i]++;
                }
            }
            parity ^= 1;
            /* update extreme-visit tracking */
            for (int i = 0; i < R; i++) {
                int lab = rep[i]->label;
                if (i == 0) {
                    if (last_extreme[lab] == 1) { traversals[lab]++; }
                    if (last_extreme[lab] == 1 && traversals[lab] % 2 == 0) round_trips[lab]++;
                    last_extreme[lab] = -1;
                } else if (i == R - 1) {
                    if (last_extreme[lab] == -1) { traversals[lab]++; }
                    if (last_extreme[lab] == -1 && traversals[lab] % 2 == 0) round_trips[lab]++;
                    last_extreme[lab] = 1;
                }
            }
        }
        if (done % record_every == 0 || done == proposals) {
            for (int i = 0; i < R; i++) {
                double f = 2.0 * rep[i]->rel / ((double)N * (N - 1));
                fprintf(out, "%ld,%d,%.6f,%d,%.6f,%.8f,%.8f,%ld,%d,%d,%ld\n",
                        done, i, betas[i], rep[i]->label, rep[i]->S, rep[i]->S / N, f,
                        rep[i]->rel, rep[i]->nl, height_of(rep[i]->fut), rep[i]->acc);
            }
        }
        if (snap && snapshot_every > 0 && done > burnin && done % snapshot_every == 0) {
            for (int i = 0; i < R; i++) {
                int want = 0;
                for (int q = 0; q < n_snap_betas; q++)
                    if (fabs(betas[i] - snap_betas[q]) < 1e-9) want = 1;
                if (!want) continue;
                fprintf(snap, "SNAP %ld %.6f\n", done, betas[i]);
                for (int r = 0; r < N; r++) {
                    for (int w = 0; w < W; w++)
                        fprintf(snap, "%016llx", (unsigned long long)rep[i]->fut[r][w]);
                    fprintf(snap, "\n");
                }
            }
        }
    }
    if (out != stdout) fclose(out);
    if (snap) fclose(snap);
    if (swap_path) {
        FILE *sf = fopen(swap_path, "w");
        fprintf(sf, "slot_lo,beta_lo,beta_hi,attempts,accepted,rate,attempts_postburn,accepted_postburn,rate_postburn\n");
        for (int i = 0; i + 1 < R; i++)
            fprintf(sf, "%d,%.6f,%.6f,%ld,%ld,%.6f,%ld,%ld,%.6f\n", i, betas[i], betas[i + 1],
                    swap_att[i], swap_acc[i],
                    swap_att[i] ? (double)swap_acc[i] / swap_att[i] : 0.0,
                    swap_att_post[i], swap_acc_post[i],
                    swap_att_post[i] ? (double)swap_acc_post[i] / swap_att_post[i] : 0.0);
        fclose(sf);
    }
    long tot_trav = 0, tot_rt = 0;
    for (int i = 0; i < R; i++) { tot_trav += traversals[i]; tot_rt += round_trips[i]; }
    fprintf(stderr, "done N=%d R=%d init=%s proposals/replica=%ld traversals=%ld round_trips=%ld\n",
            N, R, init, proposals, tot_trav, tot_rt);
    /* machine-readable summary line for the runner */
    printf("PTSUMMARY traversals=%ld round_trips=%ld\n", tot_trav, tot_rt);
    return 0;
}
