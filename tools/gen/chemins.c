// Recherche des chemins du réseau de routes de Fiora (grille de 16 m).
// Coût d'un pas : longueur × terrain × (1 + (pente du pas / pente douce)²), très cher au-delà de la pente
// maximale de la classe ; les rivières se traversent (pont) mais coûtent cher ; lacs et mer interdits.
// Les routes déjà tracées coûtent moins : les nouvelles s'y raccordent au lieu de les doubler.
// 16 voisins (pas de cavalier) pour des angles plus doux.
//
// gcc -O3 -march=native -ffast-math chemins.c -o chemins -lm
// ./chemins grille.bin requetes.txt sortie.txt [etat_reseau.u8]
//   grille.bin : int32 N, float32 h[N*N], uint8 eau[N*N] (0 terre, 1 rivière, 2 interdit), uint8 terrain[N*N] (coût ×10)
//   requetes.txt : une par ligne « genre classe sx sz tx tz » (genre 0 : vers un point, 1 : vers le réseau)
//   sortie.txt : « id classe n i0 j0 i1 j1 ... » (chemin vide si impossible)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>

static int N;
static float *H;
static uint8_t *EAU, *TER, *ROUTE;
static float *G;
static int32_t *PAR;
static uint32_t *VU;      // numéro de la recherche qui a touché la case (évite de tout remettre à zéro)
static uint32_t RECH = 0;

typedef struct { float f; int32_t c; } Noeud;
static Noeud *TAS; static int NT, CAP;
static void push(float f, int32_t c) {
	if (NT >= CAP) { CAP = CAP ? CAP * 2 : 1 << 20; TAS = realloc(TAS, CAP * sizeof(Noeud)); }
	int i = NT++;
	while (i > 0) { int p = (i - 1) >> 1; if (TAS[p].f <= f) break; TAS[i] = TAS[p]; i = p; }
	TAS[i].f = f; TAS[i].c = c;
}
static Noeud pop(void) {
	Noeud r = TAS[0], x = TAS[--NT];
	int i = 0;
	for (;;) {
		int a = 2 * i + 1; if (a >= NT) break;
		int b = a + 1; if (b < NT && TAS[b].f < TAS[a].f) a = b;
		if (TAS[a].f >= x.f) break;
		TAS[i] = TAS[a]; i = a;
	}
	if (NT > 0) TAS[i] = x;
	return r;
}

static const int DI[16] = { 1, -1, 0, 0, 1, 1, -1, -1, 2, 2, -2, -2, 1, -1, 1, -1 };
static const int DJ[16] = { 0, 0, 1, -1, 1, -1, 1, -1, 1, -1, 1, -1, 2, 2, -2, -2 };
// classe 1 : route royale, 2 : route, 3 : sentier
static const float PDOUCE[4] = { 0, 0.05f, 0.068f, 0.11f };
static const float PMAX[4] = { 0, 0.11f, 0.14f, 0.26f };
static const float PONT[4] = { 0, 14.0f, 16.0f, 22.0f };

static float cout_pas(int a, int b, int k, int cl) {
	if (EAU[b] == 2) return -1.0f;
	int ai = a % N, aj = a / N;
	int riv = EAU[b] == 1;
	if (k >= 8) {   // pas de cavalier : les deux cases traversées comptent aussi
		int sdi = (DI[k] > 0) - (DI[k] < 0), sdj = (DJ[k] > 0) - (DJ[k] < 0);
		int m1, m2;
		if (abs(DI[k]) == 2) { m1 = aj * N + (ai + sdi); m2 = (aj + DJ[k]) * N + (ai + sdi); }
		else { m1 = (aj + sdj) * N + ai; m2 = (aj + sdj) * N + (ai + DI[k]); }
		if (EAU[m1] == 2 || EAU[m2] == 2) return -1.0f;
		riv |= EAU[m1] == 1 || EAU[m2] == 1;
	} else if (k >= 4) {   // diagonale : pas entre deux cases interdites
		if (EAU[aj * N + ai + DI[k]] == 2 && EAU[(aj + DJ[k]) * N + ai] == 2) return -1.0f;
	}
	float L = 16.0f * sqrtf((float)(DI[k] * DI[k] + DJ[k] * DJ[k]));
	float g = fabsf(H[b] - H[a]) / L;
	float q = g / PDOUCE[cl];
	float c = L * (TER[b] * 0.1f) * (1.0f + q * q);
	if (g > PMAX[cl]) c *= 25.0f;
	if (riv) c += L * PONT[cl];
	if (ROUTE[b]) c *= (ROUTE[b] <= cl ? 0.38f : 0.55f);
	return c;
}

// genre 0 : de s vers t ; genre 1 : de s vers la case de réseau la plus proche (en coût)
static int chercher(int genre, int cl, int s, int t, int32_t *out, int maxout) {
	RECH++;
	NT = 0;
	int ti = t % N, tj = t / N;
	G[s] = 0.0f; PAR[s] = -1; VU[s] = RECH;
	push(0.0f, s);
	int fin = -1;
	while (NT > 0) {
		Noeud nd = pop();
		int a = nd.c;
		float ga = G[a];
		if (genre == 0) {
			if (a == t) { fin = a; break; }
			int ai = a % N, aj = a / N;
			float hh = 16.0f * sqrtf((float)((ai - ti) * (ai - ti) + (aj - tj) * (aj - tj))) * 0.42f;
			if (nd.f > ga + hh + 1e-3f) continue;
		} else {
			if (nd.f > ga + 1e-3f) continue;
			if (a != s && ROUTE[a]) { fin = a; break; }
		}
		int ai = a % N, aj = a / N;
		for (int k = 0; k < 16; k++) {
			int bi = ai + DI[k], bj = aj + DJ[k];
			if (bi < 1 || bj < 1 || bi >= N - 1 || bj >= N - 1) continue;
			int b = bj * N + bi;
			float c = cout_pas(a, b, k, cl);
			if (c < 0.0f) continue;
			float gb = ga + c;
			if (VU[b] != RECH || gb < G[b]) {
				VU[b] = RECH; G[b] = gb; PAR[b] = a;
				float hb = 0.0f;
				if (genre == 0) hb = 16.0f * sqrtf((float)((bi - ti) * (bi - ti) + (bj - tj) * (bj - tj))) * 0.42f;
				push(gb + hb, b);
			}
		}
	}
	if (fin < 0) return 0;
	int n = 0;
	for (int c = fin; c >= 0 && n < maxout; c = PAR[c]) out[n++] = c;
	// à l'endroit : du départ vers l'arrivée
	for (int i = 0; i < n / 2; i++) { int32_t x = out[i]; out[i] = out[n - 1 - i]; out[n - 1 - i] = x; }
	return n;
}

int main(int argc, char **argv) {
	if (argc < 4) { fprintf(stderr, "usage: chemins grille.bin requetes.txt sortie.txt\n"); return 1; }
	FILE *f = fopen(argv[1], "rb");
	if (!f) return 1;
	if (fread(&N, 4, 1, f) != 1) return 1;
	size_t NN = (size_t)N * N;
	H = malloc(NN * 4); EAU = malloc(NN); TER = malloc(NN); ROUTE = calloc(NN, 1);
	G = malloc(NN * 4); PAR = malloc(NN * 4); VU = calloc(NN, 4);
	if (fread(H, 4, NN, f) != NN || fread(EAU, 1, NN, f) != NN || fread(TER, 1, NN, f) != NN) return 1;
	fclose(f);
	// état du réseau (facultatif) : on repart des routes déjà tracées et on l'enregistre à la fin
	if (argc >= 5) {
		FILE *e = fopen(argv[4], "rb");
		if (e) { if (fread(ROUTE, 1, NN, e) != NN) memset(ROUTE, 0, NN); fclose(e); }
	}
	FILE *q = fopen(argv[2], "r"), *o = fopen(argv[3], "w");
	int genre, cl, sx, sz, tx, tz, id = 0;
	int32_t *chemin = malloc(sizeof(int32_t) * 400000);
	while (fscanf(q, "%d %d %d %d %d %d", &genre, &cl, &sx, &sz, &tx, &tz) == 6) {
		int s = sz * N + sx, t = tz * N + tx;
		int n = 0;
		if (EAU[s] != 2 && (genre == 1 || EAU[t] != 2)) n = chercher(genre, cl, s, t, chemin, 400000);
		fprintf(o, "%d %d %d", id, cl, n);
		for (int i = 0; i < n; i++) {
			int c = chemin[i];
			fprintf(o, " %d %d", c % N, c / N);
			if (ROUTE[c] == 0 || ROUTE[c] > cl) ROUTE[c] = (uint8_t)cl;
		}
		fprintf(o, "\n");
		fflush(o);
		fprintf(stderr, "requête %d (genre %d, classe %d) : %d cases\n", id, genre, cl, n);
		id++;
	}
	fclose(o);
	if (argc >= 5) { FILE *e = fopen(argv[4], "wb"); fwrite(ROUTE, 1, NN, e); fclose(e); }
	return 0;
}
