// gen_monde.c — relief du nouveau royaume de Drakaina Tail (32,8 × 32,8 km)
//
// Étape A (1024², 32 m) : soulèvement des montagnes et érosion des rivières (loi de puissance
//   du courant, schéma implicite de Braun & Willett), lissage des versants.
// Étape B (4097², 8 m)  : détails, gouttes de pluie (érosion hydraulique), éboulis,
//   réseau des rivières, lacs, lits creusés.
//
// gcc -O3 -march=native -ffast-math -fopenmp gen_monde.c -o gen_monde -lm
// ./gen_monde <graine> <dossier de sortie>
//
// Sorties : hauteur.f32 (4097² flottants, m), eau.f32 (niveau de l'eau ou -1000),
//           aire.f32 (aire drainée en km²), rivieres.txt, lacs.txt, apercu_a.f32 (1024²)

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <omp.h>

#define WORLD 32768.0f
#define NA 1024
#define NB 4097
static const float DXA = WORLD / NA;          // 32 m
static const float DXB = WORLD / (NB - 1);    // 8 m

// ------------------------------------------------------------------ bruit
static int perm[512];
static void noise_seed(uint32_t s) {
	int p[256];
	for (int i = 0; i < 256; i++) p[i] = i;
	for (int i = 255; i > 0; i--) {
		s = s * 1664525u + 1013904223u;
		int j = (int)((s >> 8) % (uint32_t)(i + 1));
		int t = p[i]; p[i] = p[j]; p[j] = t;
	}
	for (int i = 0; i < 512; i++) perm[i] = p[i & 255];
}
static inline float fade(float t) { return t * t * t * (t * (t * 6 - 15) + 10); }
static inline float grad2(int h, float x, float y) {
	switch (h & 7) {
	case 0: return x + y; case 1: return -x + y; case 2: return x - y; case 3: return -x - y;
	case 4: return x; case 5: return -x; case 6: return y; default: return -y;
	}
}
static float perlin(float x, float y) {
	int xi = (int)floorf(x), yi = (int)floorf(y);
	float xf = x - xi, yf = y - yi;
	xi &= 255; yi &= 255;
	float u = fade(xf), v = fade(yf);
	int aa = perm[perm[xi] + yi], ab = perm[perm[xi] + yi + 1];
	int ba = perm[perm[xi + 1] + yi], bb = perm[perm[xi + 1] + yi + 1];
	float x1 = grad2(aa, xf, yf) + u * (grad2(ba, xf - 1, yf) - grad2(aa, xf, yf));
	float x2 = grad2(ab, xf, yf - 1) + u * (grad2(bb, xf - 1, yf - 1) - grad2(ab, xf, yf - 1));
	return (x1 + v * (x2 - x1)) * 0.7f;
}
static float fbm(float x, float y, int oct) {
	float s = 0, a = 1, n = 0;
	for (int i = 0; i < oct; i++) { s += a * perlin(x, y); n += a; a *= 0.5f; x = x * 2.03f + 17.1f; y = y * 2.03f - 9.7f; }
	return s / n;
}
static float ridged(float x, float y, int oct) {
	float s = 0, a = 1, n = 0, w = 1;
	for (int i = 0; i < oct; i++) {
		float r = 1.0f - fabsf(perlin(x, y));
		r *= r; r *= w; w = fminf(1.0f, r * 1.6f);
		s += a * r; n += a; a *= 0.5f; x = x * 2.07f + 5.3f; y = y * 2.07f + 11.9f;
	}
	return s / n;
}
static inline float smooth01(float e0, float e1, float x) {
	float t = (x - e0) / (e1 - e0); t = t < 0 ? 0 : (t > 1 ? 1 : t); return t * t * (3 - 2 * t);
}

// ------------------------------------------------------------------ dessin du royaume de Fiora
// u vers l'est, v vers le sud (0..1 ; 0,01 = 328 m). Le continent entoure la mer du Couchant :
// terres des neiges au nord, cœur du royaume au centre, jungles puis désert au sud,
// Edoria derrière la chaîne de l'est. La mer fait le tour de la carte.
typedef struct { float u, v; } P2;
typedef struct { float u, v, s; } P3;
static float seg_t(float u, float v, P2 a, P2 b, float *tt) {
	float dx = b.u - a.u, dy = b.v - a.v, L2 = dx * dx + dy * dy;
	float t = ((u - a.u) * dx + (v - a.v) * dy) / (L2 > 1e-12f ? L2 : 1e-12f);
	t = t < 0 ? 0 : (t > 1 ? 1 : t);
	float px = a.u + t * dx - u, py = a.v + t * dy - v;
	if (tt) *tt = t;
	return sqrtf(px * px + py * py);
}
// distance à une ligne de points et force interpolée au point le plus proche
static float line_feat(float u, float v, const P3 *p, int n, float *s) {
	float d = 1e9f, sb = 0;
	for (int i = 0; i + 1 < n; i++) {
		float t; float e = seg_t(u, v, (P2){p[i].u, p[i].v}, (P2){p[i + 1].u, p[i + 1].v}, &t);
		if (e < d) { d = e; sb = p[i].s + (p[i + 1].s - p[i].s) * t; }
	}
	if (s) *s = sb;
	return d;
}
static float ell(float u, float v, float cu, float cv, float ru, float rv, float ang) {
	float c = cosf(ang), s = sinf(ang);
	float x = (u - cu) * c + (v - cv) * s, y = -(u - cu) * s + (v - cv) * c;
	return sqrtf((x / ru) * (x / ru) + (y / rv) * (y / rv));      // < 1 dedans
}

// côte du continent (points de contrôle, lissés en courbe de Catmull-Rom)
static const P2 COTE[] = {
	{0.050f, 0.120f}, {0.075f, 0.075f}, {0.120f, 0.060f}, {0.170f, 0.045f}, {0.215f, 0.035f}, {0.250f, 0.060f}, {0.290f, 0.085f}, {0.330f, 0.070f},
	{0.380f, 0.042f}, {0.430f, 0.040f}, {0.470f, 0.065f}, {0.520f, 0.072f}, {0.570f, 0.052f}, {0.620f, 0.030f}, {0.665f, 0.040f}, {0.700f, 0.070f},
	{0.750f, 0.062f}, {0.800f, 0.045f}, {0.860f, 0.060f}, {0.910f, 0.040f}, {0.950f, 0.060f}, {0.960f, 0.110f}, {0.948f, 0.170f}, {0.915f, 0.215f},
	{0.885f, 0.262f}, {0.890f, 0.310f}, {0.925f, 0.335f}, {0.960f, 0.380f}, {0.978f, 0.440f}, {0.972f, 0.520f}, {0.950f, 0.575f}, {0.915f, 0.615f},
	{0.895f, 0.660f}, {0.905f, 0.705f}, {0.940f, 0.735f}, {0.962f, 0.790f}, {0.966f, 0.860f}, {0.945f, 0.915f}, {0.900f, 0.935f}, {0.850f, 0.915f},
	{0.800f, 0.935f}, {0.750f, 0.958f}, {0.690f, 0.962f}, {0.640f, 0.940f}, {0.595f, 0.912f}, {0.545f, 0.905f}, {0.500f, 0.925f}, {0.465f, 0.955f},
	{0.420f, 0.972f}, {0.370f, 0.968f}, {0.320f, 0.948f}, {0.270f, 0.960f}, {0.210f, 0.975f}, {0.150f, 0.966f}, {0.100f, 0.945f}, {0.065f, 0.910f},
	{0.048f, 0.865f}, {0.058f, 0.825f}, {0.090f, 0.795f}, {0.135f, 0.792f}, {0.175f, 0.770f}, {0.215f, 0.778f}, {0.250f, 0.765f}, {0.275f, 0.735f},
	{0.296f, 0.700f}, {0.303f, 0.660f}, {0.288f, 0.632f}, {0.282f, 0.600f}, {0.300f, 0.570f}, {0.318f, 0.545f}, {0.312f, 0.512f}, {0.318f, 0.482f},
	{0.334f, 0.452f}, {0.326f, 0.420f}, {0.305f, 0.395f}, {0.282f, 0.372f}, {0.262f, 0.352f}, {0.235f, 0.338f}, {0.200f, 0.330f}, {0.165f, 0.315f},
	{0.130f, 0.300f}, {0.100f, 0.282f}, {0.070f, 0.255f}, {0.052f, 0.215f}, {0.040f, 0.170f}};
#define NCOTE (int)(sizeof COTE / sizeof COTE[0])
#define SUBC 10
static P2 cote_s[NCOTE * SUBC];
static void cote_init(void) {
	for (int i = 0; i < NCOTE; i++) {
		P2 p0 = COTE[(i + NCOTE - 1) % NCOTE], p1 = COTE[i], p2 = COTE[(i + 1) % NCOTE], p3 = COTE[(i + 2) % NCOTE];
		for (int k = 0; k < SUBC; k++) {
			float t = (float)k / SUBC, t2 = t * t, t3 = t2 * t;
			P2 q;
			q.u = 0.5f * (2 * p1.u + (-p0.u + p2.u) * t + (2 * p0.u - 5 * p1.u + 4 * p2.u - p3.u) * t2 + (-p0.u + 3 * p1.u - 3 * p2.u + p3.u) * t3);
			q.v = 0.5f * (2 * p1.v + (-p0.v + p2.v) * t + (2 * p0.v - 5 * p1.v + 4 * p2.v - p3.v) * t2 + (-p0.v + 3 * p1.v - 3 * p2.v + p3.v) * t3);
			cote_s[i * SUBC + k] = q;
		}
	}
}
static float cote_sdist(float u, float v) {       // > 0 dans les terres
	int n = NCOTE * SUBC; float d = 1e9f; int in = 0;
	for (int i = 0, j = n - 1; i < n; j = i++) {
		P2 a = cote_s[j], b = cote_s[i];
		float e = seg_t(u, v, a, b, NULL); if (e < d) d = e;
		if (((a.v > v) != (b.v > v)) && (u < (b.u - a.u) * (v - a.v) / (b.v - a.v) + a.u)) in = !in;
	}
	return in ? d : -d;
}

// îles : centre, rayons, angle, soulèvement, forme (0 ronde, 1 découpée)
typedef struct { float u, v, ru, rv, ang, up, cut; } Ile;
static const Ile ILES[] = {
	{0.226f, 0.494f, 0.030f, 0.020f, 0.35f, 0.32f, 1},   // Tenrya
	{0.268f, 0.428f, 0.006f, 0.005f, 0.0f, 0.10f, 0},    // Tour du Paradis
	{0.262f, 0.622f, 0.017f, 0.011f, -0.5f, 0.18f, 1},   // Galunéa
	{0.192f, 0.348f, 0.012f, 0.009f, 0.3f, 0.09f, 1},    // Solvane
	{0.152f, 0.392f, 0.016f, 0.011f, 0.7f, 0.11f, 1},    // Azuria
	{0.118f, 0.470f, 0.014f, 0.012f, 0.1f, 0.10f, 1},    // Brumeval
	{0.146f, 0.566f, 0.017f, 0.010f, -0.3f, 0.09f, 1},   // Corallis
	{0.186f, 0.648f, 0.012f, 0.008f, 0.4f, 0.08f, 1},    // Phare-Saint
	{0.072f, 0.560f, 0.030f, 0.020f, 0.9f, 0.07f, 1},    // Île de Corail
	{0.088f, 0.430f, 0.010f, 0.007f, 0.2f, 0.07f, 1},    // Îlot des Forgerons
	{0.072f, 0.352f, 0.024f, 0.022f, 0.0f, 0.05f, 0},    // Île Brasier (le volcan est posé ensuite)
	// îlots de l'archipel
	{0.045f, 0.470f, 0.005f, 0.004f, 0.3f, 0.04f, 1}, {0.040f, 0.625f, 0.006f, 0.004f, 1.0f, 0.04f, 1},
	{0.100f, 0.655f, 0.005f, 0.004f, 0.2f, 0.04f, 1}, {0.060f, 0.700f, 0.007f, 0.004f, -0.4f, 0.04f, 1},
	{0.115f, 0.720f, 0.005f, 0.004f, 0.6f, 0.04f, 1}, {0.040f, 0.400f, 0.005f, 0.004f, 0.0f, 0.04f, 1},
	{0.110f, 0.330f, 0.005f, 0.004f, 0.8f, 0.04f, 1}, {0.105f, 0.520f, 0.004f, 0.003f, 0.0f, 0.03f, 1},
	{0.035f, 0.530f, 0.004f, 0.003f, 0.5f, 0.03f, 1}, {0.130f, 0.610f, 0.004f, 0.003f, 0.1f, 0.03f, 1},
	{0.075f, 0.770f, 0.005f, 0.004f, 0.4f, 0.03f, 1}, {0.140f, 0.700f, 0.004f, 0.003f, 0.0f, 0.03f, 1},
	{0.165f, 0.450f, 0.004f, 0.003f, 0.9f, 0.03f, 1}, {0.200f, 0.580f, 0.004f, 0.003f, 0.3f, 0.03f, 1},
	{0.240f, 0.370f, 0.004f, 0.003f, 0.0f, 0.03f, 1}, {0.215f, 0.720f, 0.005f, 0.003f, -0.2f, 0.03f, 1}};
#define NILES (int)(sizeof ILES / sizeof ILES[0])
static const float VOLCAN_U = 0.072f, VOLCAN_V = 0.352f;

// fjords du nord (lignes sinueuses, largeur) et petites baies
static const P3 FJ1[] = {{0.400f, 0.035f, 0.0045f}, {0.406f, 0.074f, 0.0035f}, {0.395f, 0.106f, 0.0018f}};
static const P3 FJ2[] = {{0.620f, 0.025f, 0.0050f}, {0.628f, 0.064f, 0.0040f}, {0.616f, 0.096f, 0.0028f}, {0.622f, 0.116f, 0.0014f}};
static const P3 FJ3[] = {{0.800f, 0.040f, 0.0045f}, {0.794f, 0.078f, 0.0030f}, {0.802f, 0.100f, 0.0016f}};
static const P3 FJ4[] = {{0.170f, 0.040f, 0.0040f}, {0.163f, 0.074f, 0.0020f}};
static const P3 FJ5[] = {{0.910f, 0.035f, 0.0040f}, {0.916f, 0.072f, 0.0020f}};
static const P3 FJ6[] = {{0.520f, 0.068f, 0.0035f}, {0.526f, 0.096f, 0.0016f}};
static const struct { const P3 *p; int n; } FJORDS[] = {{FJ1, 3}, {FJ2, 4}, {FJ3, 3}, {FJ4, 2}, {FJ5, 2}, {FJ6, 2}};
static const float CREUX[][5] = {
	{0.316f, 0.500f, 0.012f, 0.007f, 0.0f}};     // estuaire de Hargane

static float landness(float u, float v) {
	float uu = u + 0.040f * fbm(u * 3.5f + 3.1f, v * 3.5f + 7.7f, 3) + 0.016f * fbm(u * 12.0f - 2.0f, v * 12.0f + 4.0f, 3) + 0.006f * fbm(u * 40.0f, v * 40.0f, 3);
	float vv = v + 0.040f * fbm(u * 3.5f - 4.4f, v * 3.5f + 1.3f, 3) + 0.016f * fbm(u * 12.0f + 9.0f, v * 12.0f - 6.0f, 3) + 0.006f * fbm(u * 40.0f + 7, v * 40.0f - 3, 3);
	float l = cote_sdist(uu, vv) + 0.0025f * fbm(u * 60.0f, v * 60.0f, 3);
	for (int k = 0; k < 6; k++) {
		float w; float d = line_feat(uu + 0.004f * fbm(u * 70.0f, v * 70.0f, 2), vv, FJORDS[k].p, FJORDS[k].n, &w);
		l = fminf(l, (d - w) * 0.6f);
	}
	for (int k = 0; k < (int)(sizeof CREUX / sizeof CREUX[0]); k++)
		l = fminf(l, (ell(uu, vv, CREUX[k][0], CREUX[k][1], CREUX[k][2], CREUX[k][3], CREUX[k][4]) - 1.0f) * 0.012f);
	for (int k = 0; k < NILES; k++) {
		const Ile *I = &ILES[k];
		float w = I->cut ? 0.35f * fbm(u * 40.0f + k * 7.0f, v * 40.0f - k * 3.0f, 4) : 0.08f * fbm(u * 30.0f, v * 30.0f, 3);
		float e = ell(uu, vv, I->u, I->v, I->ru, I->rv, I->ang) + w;
		l = fmaxf(l, (1.0f - e) * fminf(I->ru, I->rv) * 0.8f);
	}
	return l;
}

// chaînes : points (u, v, force)
static const P3 R_NORD[] = {{0.230f, 0.112f, 0.40f}, {0.330f, 0.100f, 0.85f}, {0.420f, 0.112f, 1.05f}, {0.500f, 0.104f, 0.98f},
	{0.580f, 0.112f, 0.90f}, {0.680f, 0.100f, 0.80f}, {0.780f, 0.110f, 0.78f}, {0.870f, 0.112f, 0.75f}, {0.900f, 0.130f, 0.72f}};
static const P3 R_EST[] = {{0.900f, 0.130f, 0.72f}, {0.868f, 0.220f, 0.66f}, {0.840f, 0.330f, 0.62f}, {0.846f, 0.420f, 0.30f},
	{0.832f, 0.500f, 0.60f}, {0.842f, 0.600f, 0.64f}, {0.830f, 0.700f, 0.56f}, {0.840f, 0.800f, 0.42f}, {0.858f, 0.880f, 0.26f}};
static const P3 E1[] = {{0.420f, 0.115f, 0.62f}, {0.392f, 0.180f, 0.42f}, {0.362f, 0.245f, 0.16f}};
static const P3 E2[] = {{0.600f, 0.110f, 0.60f}, {0.622f, 0.170f, 0.40f}, {0.600f, 0.245f, 0.15f}};
static const P3 E3[] = {{0.750f, 0.108f, 0.48f}, {0.722f, 0.180f, 0.34f}, {0.700f, 0.262f, 0.14f}};
static const P3 E4[] = {{0.846f, 0.330f, 0.50f}, {0.770f, 0.340f, 0.22f}, {0.720f, 0.360f, 0.08f}};
static const P3 E5[] = {{0.836f, 0.560f, 0.45f}, {0.900f, 0.600f, 0.20f}, {0.935f, 0.640f, 0.08f}};
// massifs : centre, rayon, force
static const float MASSIFS[][4] = {
	{0.470f, 0.338f, 0.030f, 0.55f},   // monts de Hosenkaï
	{0.402f, 0.404f, 0.020f, 0.52f},   // mont Hakoré (sommet un peu décentré, épaulements)
	{0.391f, 0.413f, 0.012f, 0.22f}, {0.412f, 0.397f, 0.010f, 0.18f},
	{0.346f, 0.432f, 0.022f, 0.15f},   // collines d'Onibra
	{0.452f, 0.408f, 0.018f, 0.10f},   // bois de Shirotsuki
	{0.588f, 0.536f, 0.034f, 0.18f},   // collines de l'est
	{0.205f, 0.066f, 0.018f, 0.75f},   // cap des Aurores
	{0.440f, 0.620f, 0.040f, 0.08f},   // coteaux de Mildane
	{0.700f, 0.500f, 0.050f, 0.07f}};  // plaines de l'Est lointain
// rivières dessinées (couloirs où l'eau doit passer)
static const P2 F1[] = {{0.540f, 0.476f}, {0.522f, 0.490f}, {0.500f, 0.495f}, {0.478f, 0.505f}, {0.455f, 0.500f}, {0.432f, 0.508f},
	{0.410f, 0.498f}, {0.392f, 0.486f}, {0.372f, 0.493f}, {0.352f, 0.503f}, {0.335f, 0.498f}, {0.318f, 0.502f}};
static const P2 F2[] = {{0.828f, 0.655f}, {0.800f, 0.672f}, {0.770f, 0.700f}, {0.735f, 0.705f}, {0.700f, 0.722f}, {0.665f, 0.716f},
	{0.630f, 0.735f}, {0.590f, 0.752f}, {0.555f, 0.744f}, {0.520f, 0.758f}, {0.480f, 0.766f}, {0.445f, 0.752f}, {0.410f, 0.760f},
	{0.375f, 0.748f}, {0.345f, 0.752f}, {0.315f, 0.742f}, {0.292f, 0.738f}};
static const P2 F3[] = {{0.836f, 0.770f}, {0.815f, 0.783f}, {0.800f, 0.775f}, {0.785f, 0.797f}, {0.765f, 0.805f}, {0.752f, 0.826f},
	{0.733f, 0.828f}, {0.718f, 0.846f}, {0.700f, 0.852f}, {0.690f, 0.872f}, {0.672f, 0.880f}, {0.668f, 0.902f}, {0.652f, 0.912f},
	{0.650f, 0.935f}, {0.642f, 0.972f}};
static const P2 F4[] = {{0.200f, 0.160f}, {0.190f, 0.205f}, {0.172f, 0.250f}, {0.150f, 0.285f}};
static const P2 F5[] = {{0.520f, 0.250f}, {0.512f, 0.300f}, {0.504f, 0.360f}, {0.522f, 0.410f}, {0.540f, 0.455f}};
static const P2 F6[] = {{0.600f, 0.620f}, {0.582f, 0.660f}, {0.560f, 0.700f}, {0.548f, 0.750f}};
static const P2 F7[] = {{0.856f, 0.410f}, {0.892f, 0.448f}, {0.930f, 0.470f}, {0.962f, 0.478f}};
static const struct { const P2 *p; int n; float w; } FLEUVES[] = {{F1, 12, 1.0f}, {F2, 17, 1.0f}, {F3, 15, 1.0f}, {F4, 4, 0.7f},
	{F5, 5, 0.8f}, {F6, 4, 0.7f}, {F7, 4, 0.7f}};
#define NFLEUVES 7
// plateaux (reliefs anciens) : centre, rayons, angle, hauteur (m), épaisseur de la roche dure du dessus (m)
// Sous ce chapeau dur, la roche est tendre : les rivières qui le percent y creusent vite des canyons.
static const float PLATEAUX[][7] = {
	{0.528f, 0.414f, 0.030f, 0.021f, 0.3f, 130.0f, 30.0f},   // plateau d'Éras
	{0.690f, 0.862f, 0.112f, 0.068f, 0.25f, 400.0f, 45.0f},  // plateau du canyon Écarlate
	{0.905f, 0.470f, 0.045f, 0.110f, 0.0f, 70.0f, 20.0f}};   // terres d'Edoria
#define NPLAT 3
// hauteur de départ ajoutée par les plateaux ; *cap = altitude du dessous de la roche dure (-1e9 hors plateau)
static float plateau(float u, float v, float *cap) {
	float hh = 0, cp = -1e9f;
	for (int i = 0; i < NPLAT; i++) {
		float ru = PLATEAUX[i][2], k1 = 2.2f / ru;
		float e = ell(u, v, PLATEAUX[i][0], PLATEAUX[i][1], ru, PLATEAUX[i][3], PLATEAUX[i][4]);
		e += 0.45f * fbm(u * k1 + i * 7.0f, v * k1 - i * 3.0f, 4) + 0.18f * fbm(u * k1 * 3.0f + 1.0f, v * k1 * 3.0f, 3);
		float m = smooth01(1.04f, 0.96f, e);
		float bt = fbm(u * k1 * 4.0f + 11.0f, v * k1 * 4.0f - 5.0f, 3);
		m = fmaxf(m, smooth01(0.26f, 0.30f, bt) * smooth01(1.45f, 1.12f, e));      // buttes isolées
		float top = PLATEAUX[i][5];
		if (i == 1) {     // le plateau du canyon penche vers la rivière qui le traverse
			float dF = 1e9f;
			for (int k = 0; k + 1 < 15; k++) { float t; float d = seg_t(u, v, F3[k], F3[k + 1], &t); if (d < dF) dF = d; }
			top -= 70.0f * expf(-dF * dF / (2 * 0.045f * 0.045f));
			top *= 1.0f - 0.97f * expf(-dF * dF / (2 * 0.005f * 0.005f));      // la rivière était là avant le plateau
		}
		hh += top * m;
		if (m > 0.01f) cp = fmaxf(cp, 8.0f + top - PLATEAUX[i][6]);
	}
	if (cap) *cap = cp;
	return hh;
}
// lacs (cuvettes) : centre, rayons, angle
static const float LACS[][5] = {
	{0.566f, 0.470f, 0.046f, 0.022f, 0.15f},  // lac d'Acalyne
	{0.606f, 0.606f, 0.022f, 0.015f, -0.3f},  // lac de Margarel
	{0.200f, 0.155f, 0.026f, 0.016f, 0.2f},   // lac Gelé
	{0.520f, 0.246f, 0.017f, 0.010f, 0.5f}};  // Fierlac
#define NLACS 4
static float fleuve_dist(float u, float v, float *w) {
	float d = 1e9f, wb = 0;
	for (int k = 0; k < NFLEUVES; k++) for (int i = 0; i + 1 < FLEUVES[k].n; i++) {
		float e = seg_t(u, v, FLEUVES[k].p[i], FLEUVES[k].p[i + 1], NULL);
		if (e < d) { d = e; wb = FLEUVES[k].w; }
	}
	if (w) *w = wb;
	return d;
}

// zones : désert (sable), erg (dunes), canyon (roche litée), jungle
static float zone_desert(float u, float v) {
	float n = 0.28f * fbm(u * 3.0f + 1.0f, v * 3.0f - 3.0f, 5), n2 = 0.20f * fbm(u * 3.0f - 7.0f, v * 3.0f + 2.0f, 5);
	return smooth01(0.770f, 0.835f, v + n) * smooth01(0.89f, 0.80f, u + n2);
}
static float zone_erg(float u, float v) {
	float n = 0.15f * fbm(u * 10.0f + 5.0f, v * 10.0f + 2.0f, 4);
	return zone_desert(u, v) * smooth01(1.05f, 0.75f, ell(u, v, 0.330f, 0.875f, 0.150f, 0.062f, 0.05f) + n);
}
static float zone_canyon(float u, float v) {
	float k1 = 2.2f / 0.112f;
	float e = ell(u, v, 0.690f, 0.862f, 0.112f, 0.068f, 0.25f) + 0.45f * fbm(u * k1 + 7.0f, v * k1 - 3.0f, 4) + 0.18f * fbm(u * k1 * 3.0f + 1.0f, v * k1 * 3.0f, 3);
	return smooth01(1.55f, 1.15f, e);
}

static float uplift(float u, float v) {
	float wu = u + 0.012f * fbm(u * 9.0f + 50.0f, v * 9.0f + 20.0f, 4), wv = v + 0.012f * fbm(u * 9.0f - 30.0f, v * 9.0f + 70.0f, 4);
	float up = 0.035f + 0.02f * fbm(u * 9.0f + 50.0f, v * 9.0f + 20.0f, 4);
	float d, s, rid = 0.70f + 0.45f * ridged(u * 22.0f + 3.0f, v * 22.0f - 8.0f, 4);
	d = line_feat(wu, wv, R_NORD, 9, &s); up += s * rid * expf(-d * d / (2 * 0.050f * 0.050f));
	d = line_feat(wu, wv, R_EST, 9, &s); up += s * rid * expf(-d * d / (2 * 0.032f * 0.032f));
	const P3 *E[] = {E1, E2, E3, E4, E5};
	for (int k = 0; k < 5; k++) { d = line_feat(wu, wv, E[k], 3, &s); up += s * rid * expf(-d * d / (2 * 0.020f * 0.020f)); }
	for (int k = 0; k < (int)(sizeof MASSIFS / sizeof MASSIFS[0]); k++) {
		float dx = wu - MASSIFS[k][0], dy = wv - MASSIFS[k][1], r = MASSIFS[k][2];
		up += MASSIFS[k][3] * (0.7f + 0.5f * rid) * expf(-(dx * dx + dy * dy) / (2 * r * r));
	}
	for (int k = 0; k < NILES; k++) {
		const Ile *I = &ILES[k];
		float e = ell(u, v, I->u, I->v, I->ru, I->rv, I->ang);
		if (e < 1.4f) up += I->up * smooth01(1.2f, 0.2f, e) * (0.7f + 0.5f * rid);
	}
	// les terres du sud, basses et plates ; l'erg encore plus
	up -= 0.012f * zone_desert(u, v);
	up = up * (1.0f - 0.55f * zone_erg(u, v)) ;
	// couloirs des rivières dessinées (sinueux)
	float w; d = fleuve_dist(u + 0.012f * fbm(u * 7.0f + 4.0f, v * 7.0f - 2.0f, 3) + 0.006f * fbm(u * 20.0f, v * 20.0f, 2), v + 0.012f * fbm(u * 7.0f - 8.0f, v * 7.0f + 6.0f, 3) + 0.006f * fbm(u * 20.0f + 5, v * 20.0f - 5, 2), &w);
	up *= 1.0f - 0.7f * w * expf(-d * d / (2 * 0.006f * 0.006f));
	// lacs : affaissement (soulèvement négatif au cœur)
	for (int k = 0; k < NLACS; k++) {
		float e = ell(wu, wv, LACS[k][0], LACS[k][1], LACS[k][2], LACS[k][3], LACS[k][4])
			+ 0.38f * fbm(u * 30.0f + k * 3.0f, v * 30.0f - k, 4) + 0.16f * fbm(u * 90.0f - k, v * 90.0f + 2.0f * k, 3);
		float b = smooth01(1.25f, 0.75f, e);
		if (k == 0 || k == 2) b *= 1.0f - 0.8f * smooth01(0.30f, 0.40f, fbm(u * 140.0f + 7.0f, v * 140.0f - 3.0f, 3)) * smooth01(1.0f, 0.6f, e);   // îles
		up = up * (1.0f - b) - 0.04f * b;
	}
	return up;
}
// érodabilité : roche litée dans le canyon (bancs durs → falaises en gradins), sol aride plus résistant au sud
static float kfac(float u, float v, float h) {
	float c = zone_canyon(u, v);
	float fr = h / 48.0f - floorf(h / 48.0f);
	float hard = smooth01(0.62f, 0.78f, fr) * smooth01(1.0f, 0.9f, fr);
	return (1.0f - 0.35f * zone_desert(u, v)) * (1.0f - 0.8f * c * hard);
}
static float dfac(float u, float v) { return 1.0f - 0.8f * zone_desert(u, v); }

// ------------------------------------------------------------------ tas binaire (priorité au plus bas)
typedef struct { float *k; int *i; int n; } Heap;
static void hpush(Heap *h, float k, int i) {
	int c = h->n++;
	while (c > 0) { int p = (c - 1) >> 1; if (h->k[p] <= k) break; h->k[c] = h->k[p]; h->i[c] = h->i[p]; c = p; }
	h->k[c] = k; h->i[c] = i;
}
static int hpop(Heap *h, float *ko) {
	int top = h->i[0]; *ko = h->k[0];
	float k = h->k[--h->n]; int id = h->i[h->n];
	int c = 0;
	for (;;) {
		int l = 2 * c + 1; if (l >= h->n) break;
		int r = l + 1, m = (r < h->n && h->k[r] < h->k[l]) ? r : l;
		if (h->k[m] >= k) break;
		h->k[c] = h->k[m]; h->i[c] = h->i[m]; c = m;
	}
	if (h->n > 0) { h->k[c] = k; h->i[c] = id; }
	return top;
}

static const int DX8[8] = {1, -1, 0, 0, 1, 1, -1, -1};
static const int DY8[8] = {0, 0, 1, -1, 1, -1, 1, -1};
static const float DD8[8] = {1, 1, 1, 1, 1.41421356f, 1.41421356f, 1.41421356f, 1.41421356f};

// remplissage des cuvettes depuis les exutoires (mer) : F, ordre de sortie, récepteurs
static void flood(int N, const float *h, const uint8_t *outlet, float *F, int *stack, int *rcv, uint8_t *vis, Heap *hp, float eps) {
	memset(vis, 0, (size_t)N * N);
	hp->n = 0;
	for (int i = 0; i < N * N; i++) if (outlet[i]) { vis[i] = 1; F[i] = h[i]; rcv[i] = i; hpush(hp, F[i], i); }
	int ns = 0; float k;
	while (hp->n > 0) {
		int c = hpop(hp, &k);
		stack[ns++] = c;
		int cx = c % N, cy = c / N;
		for (int d = 0; d < 8; d++) {
			int x = cx + DX8[d], y = cy + DY8[d];
			if (x < 0 || y < 0 || x >= N || y >= N) continue;
			int n = y * N + x;
			if (vis[n]) continue;
			vis[n] = 1;
			F[n] = fmaxf(h[n], F[c] + eps * DD8[d]);
			hpush(hp, F[n], n);
		}
	}
	// récepteur : plus forte pente sur la surface remplie
	#pragma omp parallel for schedule(static)
	for (int i = 0; i < N * N; i++) {
		if (outlet[i]) { rcv[i] = i; continue; }
		int cx = i % N, cy = i / N, best = i; float bs = 0;
		for (int d = 0; d < 8; d++) {
			int x = cx + DX8[d], y = cy + DY8[d];
			if (x < 0 || y < 0 || x >= N || y >= N) continue;
			int n = y * N + x;
			float s = (F[i] - F[n]) / DD8[d];
			if (s > bs) { bs = s; best = n; }
		}
		rcv[i] = best;
	}
}

static void drainage(int N, const int *stack, const int *rcv, float *A, float cell) {
	for (int i = 0; i < N * N; i++) A[i] = cell;
	for (int k = N * N - 1; k >= 0; k--) { int i = stack[k]; if (rcv[i] != i) A[rcv[i]] += A[i]; }
}

static float *bicubic_up(const float *a, int na, int nb) {
	float *b = malloc(sizeof(float) * nb * nb);
	#pragma omp parallel for schedule(static)
	for (int y = 0; y < nb; y++) {
		float fy = (float)y * (na - 1) / (nb - 1);
		int iy = (int)fy; float ty = fy - iy;
		for (int x = 0; x < nb; x++) {
			float fx = (float)x * (na - 1) / (nb - 1);
			int ix = (int)fx; float tx = fx - ix;
			float col[4];
			for (int j = -1; j <= 2; j++) {
				int yy = iy + j; yy = yy < 0 ? 0 : (yy >= na ? na - 1 : yy);
				float p[4];
				for (int i = -1; i <= 2; i++) { int xx = ix + i; xx = xx < 0 ? 0 : (xx >= na ? na - 1 : xx); p[i + 1] = a[yy * na + xx]; }
				col[j + 1] = p[1] + 0.5f * tx * (p[2] - p[0] + tx * (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3] + tx * (3 * (p[1] - p[2]) + p[3] - p[0])));
			}
			b[y * nb + x] = col[1] + 0.5f * ty * (col[2] - col[0] + ty * (2 * col[0] - 5 * col[1] + 4 * col[2] - col[3] + ty * (3 * (col[1] - col[2]) + col[3] - col[0])));
		}
	}
	return b;
}

static void save(const char *dir, const char *name, const void *p, size_t bytes) {
	char path[1024]; snprintf(path, sizeof path, "%s/%s", dir, name);
	FILE *f = fopen(path, "wb"); if (!f) { perror(path); exit(1); }
	fwrite(p, 1, bytes, f); fclose(f);
}

// ------------------------------------------------------------------ gouttes de pluie (érosion hydraulique)
typedef struct { uint64_t s; } Rng;
static inline float rnd(Rng *r) { r->s ^= r->s << 13; r->s ^= r->s >> 7; r->s ^= r->s << 17; return (float)((r->s >> 11) & 0xFFFFFF) / 16777216.0f; }

static void droplets(float *h, int N, int count, uint32_t seed, const uint8_t *protect) {
	const float inertia = 0.06f, cap_k = 5.0f, min_cap = 0.01f, dep = 0.3f, ero = 0.35f, evap = 0.012f, grav = 9.0f;
	const int life = 80, R = 2;
	// pinceau (rayon 2 cases)
	int bx[32], by[32]; float bw[32]; int nb = 0; float sw = 0;
	for (int y = -R; y <= R; y++) for (int x = -R; x <= R; x++) {
		float d = sqrtf((float)(x * x + y * y)); if (d > R) continue;
		bx[nb] = x; by[nb] = y; bw[nb] = 1.0f - d / (R + 0.001f); sw += bw[nb]; nb++;
	}
	for (int i = 0; i < nb; i++) bw[i] /= sw;
	#pragma omp parallel
	{
		Rng r = {seed * 2654435761ull + (uint64_t)omp_get_thread_num() * 97531ull + 1};
		#pragma omp for schedule(dynamic, 4096)
		for (int k = 0; k < count; k++) {
			float px = 2 + rnd(&r) * (N - 5), py = 2 + rnd(&r) * (N - 5);
			float dx = 0, dy = 0, sp = 1, water = 1, sed = 0;
			for (int t = 0; t < life; t++) {
				int ix = (int)px, iy = (int)py;
				if (ix < 2 || iy < 2 || ix >= N - 3 || iy >= N - 3) break;
				int c = iy * N + ix;
				if (protect && protect[c]) break;
				float fx = px - ix, fy = py - iy;
				float h00 = h[c], h10 = h[c + 1], h01 = h[c + N], h11 = h[c + N + 1];
				float gx = (h10 - h00) * (1 - fy) + (h11 - h01) * fy;
				float gy = (h01 - h00) * (1 - fx) + (h11 - h10) * fx;
				float hc = h00 * (1 - fx) * (1 - fy) + h10 * fx * (1 - fy) + h01 * (1 - fx) * fy + h11 * fx * fy;
				dx = dx * inertia - gx * (1 - inertia); dy = dy * inertia - gy * (1 - inertia);
				float L = sqrtf(dx * dx + dy * dy);
				if (L < 1e-6f) { float a = rnd(&r) * 6.2831853f; dx = cosf(a); dy = sinf(a); L = 1; }
				dx /= L; dy /= L;
				px += dx; py += dy;
				int nx = (int)px, ny = (int)py;
				if (nx < 1 || ny < 1 || nx >= N - 2 || ny >= N - 2) break;
				float nfx = px - nx, nfy = py - ny; int nc = ny * N + nx;
				float hn = h[nc] * (1 - nfx) * (1 - nfy) + h[nc + 1] * nfx * (1 - nfy) + h[nc + N] * (1 - nfx) * nfy + h[nc + N + 1] * nfx * nfy;
				float dh = hn - hc;
				float cap = fmaxf(-dh * sp * water * cap_k, min_cap);
				if (sed > cap || dh > 0) {
					float amt = dh > 0 ? fminf(dh, sed) : (sed - cap) * dep;
					sed -= amt;
					h[c] += amt * (1 - fx) * (1 - fy); h[c + 1] += amt * fx * (1 - fy);
					h[c + N] += amt * (1 - fx) * fy; h[c + N + 1] += amt * fx * fy;
				} else {
					float amt = fminf((cap - sed) * ero, -dh);
					for (int b = 0; b < nb; b++) {
						int e = (iy + by[b]) * N + ix + bx[b];
						float w = amt * bw[b];
						h[e] -= w; sed += w;
					}
				}
				sp = sqrtf(fmaxf(0.0f, sp * sp + dh * -grav));
				if (sp > 8) sp = 8;
				water *= (1 - evap);
				if (water < 0.02f) break;
			}
		}
	}
}

// éboulis : on ne dépasse pas la pente d'équilibre
static void thermal(float *h, int N, float talus, int iters, const uint8_t *fixed) {
	float *d = calloc((size_t)N * N, sizeof(float));
	for (int it = 0; it < iters; it++) {
		memset(d, 0, sizeof(float) * N * N);
		#pragma omp parallel for schedule(static)
		for (int y = 1; y < N - 1; y++) for (int x = 1; x < N - 1; x++) {
			int i = y * N + x;
			if (fixed && fixed[i]) continue;
			for (int k = 0; k < 4; k++) {
				int n = (y + DY8[k]) * N + x + DX8[k];
				float diff = h[i] - h[n] - talus;
				if (diff > 0) { float m = diff * 0.12f; d[i] -= m;
					#pragma omp atomic
					d[n] += m; }
			}
		}
		#pragma omp parallel for schedule(static)
		for (int i = 0; i < N * N; i++) h[i] += d[i];
	}
	free(d);
}

// distance (m) au bord d'un masque, chanfrein 3-4, à l'intérieur du masque
static void chamfer(const uint8_t *m, float *d, int N, float cell) {
	for (int i = 0; i < N * N; i++) d[i] = m[i] ? 1e9f : 0.0f;
	for (int y = 1; y < N; y++) for (int x = 1; x < N - 1; x++) {
		int i = y * N + x; if (!m[i]) continue;
		float v = d[i];
		v = fminf(v, d[i - 1] + 1.0f); v = fminf(v, d[i - N] + 1.0f);
		v = fminf(v, d[i - N - 1] + 1.4142f); v = fminf(v, d[i - N + 1] + 1.4142f);
		d[i] = v;
	}
	for (int y = N - 2; y >= 0; y--) for (int x = N - 2; x >= 1; x--) {
		int i = y * N + x; if (!m[i]) continue;
		float v = d[i];
		v = fminf(v, d[i + 1] + 1.0f); v = fminf(v, d[i + N] + 1.0f);
		v = fminf(v, d[i + N + 1] + 1.4142f); v = fminf(v, d[i + N - 1] + 1.4142f);
		d[i] = v;
	}
	for (int i = 0; i < N * N; i++) d[i] *= cell;
}

typedef struct { float x, z, w, a; } RNode;

static float river_width(float a) { float w = 2.0f + 3.0f * sqrtf(a); return w > 70.0f ? 70.0f : w; }

// étangs dessinés (posés à 8 m) : centre, rayon
static const float ETANGS[][3] = {
	{0.350f, 0.868f, 0.0036f},   // oasis de Sablor
	{0.392f, 0.532f, 0.0030f}, {0.428f, 0.462f, 0.0026f}, {0.332f, 0.622f, 0.0030f}, {0.700f, 0.452f, 0.0040f},
	{0.462f, 0.272f, 0.0032f}, {0.272f, 0.224f, 0.0040f}, {0.652f, 0.332f, 0.0030f}, {0.905f, 0.520f, 0.0030f}};
#define NETANGS (int)(sizeof ETANGS / sizeof ETANGS[0])

int main(int argc, char **argv) {
	uint32_t seed = argc > 1 ? (uint32_t)atoi(argv[1]) : 7;
	const char *out = argc > 2 ? argv[2] : ".";
	noise_seed(seed);
	cote_init();
	double t0 = omp_get_wtime();
	// ================================================================ étape A : 1024², 32 m
	int N = NA, NN = NA * NA;
	float *h = malloc(sizeof(float) * NN), *U = malloc(sizeof(float) * NN), *F = malloc(sizeof(float) * NN), *A = malloc(sizeof(float) * NN);
	float *land = malloc(sizeof(float) * NN), *ZD = malloc(sizeof(float) * NN), *ZC = malloc(sizeof(float) * NN), *DF = malloc(sizeof(float) * NN), *KF = malloc(sizeof(float) * NN), *CAP = malloc(sizeof(float) * NN);
	int *stack = malloc(sizeof(int) * NN), *rcv = malloc(sizeof(int) * NN);
	uint8_t *outlet = malloc(NN), *vis = malloc(NN);
	Heap hp = {malloc(sizeof(float) * NN), malloc(sizeof(int) * NN), 0};
	#pragma omp parallel for schedule(dynamic, 1024)
	for (int i = 0; i < NN; i++) {
		float u = ((i % N) + 0.5f) / N, v = ((i / N) + 0.5f) / N;
		float l = landness(u, v);
		land[i] = l;
		outlet[i] = l <= 0.0f;
		float up = uplift(u, v);
		U[i] = l > 0 ? up : 0.0f;
		ZD[i] = zone_desert(u, v); ZC[i] = zone_canyon(u, v);
		float cap; float hp0 = plateau(u, v, &cap);
		CAP[i] = cap;
		KF[i] = 1.0f - 0.35f * ZD[i];
		DF[i] = dfac(u, v) * (cap > -1e8f ? 0.25f : 1.0f);
		float w; float df = fleuve_dist(u + 0.012f * fbm(u * 7.0f + 4.0f, v * 7.0f - 2.0f, 3) + 0.006f * fbm(u * 20.0f, v * 20.0f, 2), v + 0.012f * fbm(u * 7.0f - 8.0f, v * 7.0f + 6.0f, 3) + 0.006f * fbm(u * 20.0f + 5, v * 20.0f - 5, 2), &w);
		float base = 8.0f + 300.0f * fmaxf(up, 0.0f) + hp0 + 14.0f * fbm(u * 12, v * 12, 4) - 12.0f * w * expf(-df * df / (2 * 0.005f * 0.005f));
		h[i] = l > 0 ? fmaxf(base, 1.0f) * smooth01(0.0f, 0.012f, l) + 1.0f : -fminf(160.0f, 4.0f + 3000.0f * (-l));
	}
	fprintf(stderr, "dessin (%.1f s)\n", omp_get_wtime() - t0);
	if (argc > 3 && !strcmp(argv[3], "dessin")) {
		save(out, "dessin_terre.f32", land, sizeof(float) * NN);
		save(out, "dessin_soul.f32", U, sizeof(float) * NN);
		save(out, "dessin_zd.f32", ZD, sizeof(float) * NN);
		save(out, "dessin_h0.f32", h, sizeof(float) * NN);
		return 0;
	}
	const float K = 6.0e-3f, M = 0.45f, UP = 2.5f, DIFF = 0.018f;
	int itA = 440;
	for (int it = 0; it < itA; it++) {
		flood(N, h, outlet, F, stack, rcv, vis, &hp, 1e-3f);
		drainage(N, stack, rcv, A, DXA * DXA);
		for (int k = 0; k < NN; k++) {
			int i = stack[k], j = rcv[i];
			if (j == i) continue;
			float uu = U[i] * UP;
			if (F[i] > h[i] + 0.05f) {
				if (uu < 0.0f) h[i] += uu * 0.5f;
				else h[i] += (F[i] - h[i]) * 0.2f + uu * 0.5f;
				continue;
			}
			float dd = (abs((i % N) - (j % N)) + abs(i / N - j / N) == 2 ? 1.41421356f : 1.0f) * DXA;
			float kf = KF[i];
			if (h[i] > CAP[i]) kf *= 0.10f;                 // chapeau de roche dure
			else if (ZC[i] > 0.0f) {
				float fr = h[i] / 48.0f - floorf(h[i] / 48.0f);
				float hard = smooth01(0.62f, 0.78f, fr) * smooth01(1.0f, 0.9f, fr);
				kf *= 1.0f - 0.6f * ZC[i] * hard;
			}
			float fac = K * kf * powf(A[i], M) / dd;
			float hn = (h[i] + uu + fac * h[j]) / (1.0f + fac);
			h[i] = hn > h[j] ? hn : h[j] + 1e-3f;
		}
		memcpy(F, h, sizeof(float) * NN);
		#pragma omp parallel for schedule(static)
		for (int y = 1; y < N - 1; y++) for (int x = 1; x < N - 1; x++) {
			int i = y * N + x; if (outlet[i]) continue;
			float lap = F[i - 1] + F[i + 1] + F[i - N] + F[i + N] - 4 * F[i];
			h[i] = F[i] + DIFF * DF[i] * lap;
		}
		if (it % 88 == 0) {
			float mx = 0; for (int i = 0; i < NN; i++) if (h[i] > mx) mx = h[i];
			fprintf(stderr, "A %d/%d  sommet %.0f m  (%.1f s)\n", it, itA, mx, omp_get_wtime() - t0);
		}
	}
	thermal(h, N, DXA * 0.9f, 20, outlet);
	flood(N, h, outlet, F, stack, rcv, vis, &hp, 1e-3f);
	drainage(N, stack, rcv, A, DXA * DXA / 1e6f);         // km²
	// lacs de l'étape A : grandes cuvettes ; les petites sont comblées
	int *lab = calloc((size_t)NN, sizeof(int));
	int *q = malloc(sizeof(int) * NN);
	float lake_lvl[512]; int nl = 0;
	for (int i = 0; i < NN; i++) {
		if (lab[i] || F[i] - h[i] < 1.0f) continue;
		int qh = 0, qt = 0; q[qt++] = i; lab[i] = -1;
		float lvl = F[i], maxd = 0;
		while (qh < qt) {
			int c = q[qh++];
			float dd = F[c] - h[c]; if (dd > maxd) maxd = dd;
			int cx = c % N, cy = c / N;
			for (int d = 0; d < 8; d++) {
				int x = cx + DX8[d], y = cy + DY8[d];
				if (x < 0 || y < 0 || x >= N || y >= N) continue;
				int n = y * N + x;
				if (lab[n] || F[n] - h[n] < 0.25f || fabsf(F[n] - lvl) > 0.35f) continue;
				lab[n] = -1; q[qt++] = n;
			}
		}
		if (qt >= 500 && maxd > 4.0f && nl < 500) {
			lake_lvl[nl] = lvl; nl++;
			for (int k = 0; k < qt; k++) lab[q[k]] = nl;
		} else {
			for (int k = 0; k < qt; k++) { lab[q[k]] = 0; h[q[k]] = F[q[k]]; }
		}
	}
	save(out, "apercu_a.f32", h, sizeof(float) * NN);
	// réseau des rivières (étape A) : seuil plus haut dans le désert ; les lacs coupent les rivières
	const float AMIN = 1.0f;
	uint8_t *riv = calloc((size_t)NN, 1);
	for (int i = 0; i < NN; i++) {
		float u0 = ((i % N) + 0.5f) / N, v0 = ((i / N) + 0.5f) / N;
		float am = AMIN * (1.0f + 12.0f * ZD[i] + 80.0f * zone_erg(u0, v0));
		if (A[i] >= am && !outlet[i] && lab[i] <= 0) riv[i] = 1;
	}
	int *dcount = calloc((size_t)NN + 1, sizeof(int));
	for (int i = 0; i < NN; i++) if (riv[i] && rcv[i] != i && riv[rcv[i]]) dcount[rcv[i] + 1]++;
	for (int i = 0; i < NN; i++) dcount[i + 1] += dcount[i];
	int *dlist = malloc(sizeof(int) * (dcount[NN] + 1)), *dfill = calloc((size_t)NN, sizeof(int));
	for (int i = 0; i < NN; i++) if (riv[i] && rcv[i] != i && riv[rcv[i]]) { int j = rcv[i]; dlist[dcount[j] + dfill[j]++] = i; }
	// chemins : tronc d'abord (le donneur le plus grand), puis les affluents
	typedef struct { int end, parent; } Job;
	Job *jobs = malloc(sizeof(Job) * NN); int nj = 0, jh = 0;
	for (int i = 0; i < NN; i++) if (riv[i] && (rcv[i] == i || !riv[rcv[i]])) jobs[nj++] = (Job){i, -1};
	int *pcell = malloc(sizeof(int) * NN), *pstart = malloc(sizeof(int) * (NN / 4)), *ppar = malloc(sizeof(int) * (NN / 4));
	int np = 0, ncell = 0;
	int *tmpc = malloc(sizeof(int) * NN);
	while (jh < nj && np < NN / 4 - 1) {
		Job jb = jobs[jh++];
		int nt = 0, c = jb.end;
		tmpc[nt++] = c;
		while (1) {
			int best = -1; float ba = -1;
			for (int k = dcount[c]; k < dcount[c + 1]; k++) { int d = dlist[k]; if (A[d] > ba) { ba = A[d]; best = d; } }
			for (int k = dcount[c]; k < dcount[c + 1]; k++) { int d = dlist[k]; if (d != best) jobs[nj++] = (Job){d, c}; }
			if (best < 0) break;
			c = best; tmpc[nt++] = c;
		}
		if (nt < 3) continue;
		pstart[np] = ncell; ppar[np] = jb.parent; np++;
		for (int k = nt - 1; k >= 0; k--) pcell[ncell++] = tmpc[k];     // de la source vers l'aval
	}
	pstart[np] = ncell;
	fprintf(stderr, "A fini : %d lacs, %d cours d'eau (%.1f s)\n", nl, np, omp_get_wtime() - t0);
	// ================================================================ étape B : 4097², 8 m
	float *lakeA = malloc(sizeof(float) * NN), *lvlA = malloc(sizeof(float) * NN);
	for (int i = 0; i < NN; i++) { lakeA[i] = lab[i] > 0 ? 1.0f : 0.0f; lvlA[i] = lab[i] > 0 ? lake_lvl[lab[i] - 1] : 0.0f; }
	float *hb = bicubic_up(h, NA, NB), *lb = bicubic_up(land, NA, NB), *ub = bicubic_up(U, NA, NB);
	float *lkb = bicubic_up(lakeA, NA, NB);
	free(stack); free(vis); free(hp.k); free(hp.i);
	int NAA = NA;
	N = NB; NN = NB * NB;
	float *water = malloc(sizeof(float) * NN);
	uint8_t *lakem = calloc((size_t)NN, 1);
	for (int i = 0; i < NN; i++) {
		water[i] = -1000.0f;
		if (lkb[i] > 0.5f) {
			int ax = (int)((i % N) * DXB / DXA), ay = (int)((i / N) * DXB / DXA);
			ax = ax >= NAA ? NAA - 1 : ax; ay = ay >= NAA ? NAA - 1 : ay;
			float lv = lvlA[ay * NAA + ax];
			for (int d = 0; d < 8 && lv == 0.0f; d++) { int x = ax + DX8[d], y = ay + DY8[d]; if (x >= 0 && y >= 0 && x < NAA && y < NAA) lv = lvlA[y * NAA + x]; }
			if (lv != 0.0f) { water[i] = lv; lakem[i] = 1; }
		}
	}
	// zones à 8 m
	float *zd = malloc(sizeof(float) * NN), *ze = malloc(sizeof(float) * NN), *zc = malloc(sizeof(float) * NN);
	#pragma omp parallel for schedule(static)
	for (int i = 0; i < NN; i++) {
		float u = (float)(i % N) / (N - 1), v = (float)(i / N) / (N - 1);
		zd[i] = zone_desert(u, v); ze[i] = zone_erg(u, v); zc[i] = zone_canyon(u, v);
	}
	// détails : relief marqué en montagne, très doux en plaine, rien sur l'erg (les dunes viennent après)
	#pragma omp parallel for schedule(static)
	for (int i = 0; i < NN; i++) {
		if (lb[i] <= 0 || lakem[i]) continue;
		float u = (float)(i % N) / (N - 1), v = (float)(i / N) / (N - 1);
		float x = u * WORLD, z = v * WORLD;
		float mnt = smooth01(0.22f, 0.9f, ub[i]);
		float det = fbm(x / 420.0f, z / 420.0f, 5) * (0.6f + 24.0f * mnt) + (ridged(x / 900.0f, z / 900.0f, 5) - 0.45f) * 80.0f * mnt * mnt;
		float coast = smooth01(0.0f, 0.01f, lb[i]);
		hb[i] += (det * coast + fbm(x / 70.0f, z / 70.0f, 3) * (0.25f + 1.4f * mnt)) * (1.0f - 0.85f * ze[i]);
	}
	// volcan de l'île Brasier : cône, cratère, ravines rayonnantes
	{
		float cx = VOLCAN_U * WORLD, cz = VOLCAN_V * WORLD, R = 820.0f, H = 640.0f;
		int r0 = (int)(R / DXB) + 2, ix = (int)(cx / DXB), iz = (int)(cz / DXB);
		for (int y = iz - r0; y <= iz + r0; y++) for (int x = ix - r0; x <= ix + r0; x++) {
			if (x < 0 || y < 0 || x >= N || y >= N) continue;
			int i = y * N + x;
			float dx = x * DXB - cx, dz = y * DXB - cz, r = sqrtf(dx * dx + dz * dz);
			float th = atan2f(dz, dx);
			float rr = r * (1.0f + 0.08f * fbm(cosf(th) * 3 + 5, sinf(th) * 3 - 2, 3));
			if (rr > R) continue;
			float t = 1.0f - rr / R;
			float cone = H * powf(t, 1.7f);
			float gul = (ridged(th * 9.0f, r / 140.0f, 3) - 0.5f) * 26.0f * smooth01(0.0f, 0.4f, t) * smooth01(1.0f, 0.85f, t);
			float crater = 95.0f * smooth01(150.0f, 60.0f, r);
			float hv = cone - gul - crater + 4.0f;
			if (hv > hb[i]) hb[i] = hv;
			if (lb[i] <= 0.0f) lb[i] = 0.001f;
		}
	}
	uint8_t *prot = malloc(NN);
	for (int i = 0; i < NN; i++) prot[i] = lb[i] <= 0.0f || hb[i] < 0.0f || lakem[i] || ze[i] > 0.4f;
	fprintf(stderr, "B : gouttes de pluie… (%.1f s)\n", omp_get_wtime() - t0);
	droplets(hb, N, 3500000, seed, prot);
	thermal(hb, N, DXB * 0.85f, 12, prot);
	// dunes de l'erg : crêtes perpendiculaires au vent d'ouest, face sous le vent abrupte
	#pragma omp parallel for schedule(static)
	for (int i = 0; i < NN; i++) {
		if (ze[i] <= 0.01f || lakem[i] || lb[i] <= 0) continue;
		float x = (i % N) * DXB, z = (i / N) * DXB;
		float p = x / 210.0f + 1.6f * fbm(x / 900.0f, z / 900.0f, 3) + 0.45f * sinf(z / 160.0f + 2.0f * fbm(x / 500.0f + 3, z / 500.0f, 2));
		float fr = p - floorf(p);
		float prof = fr < 0.78f ? fr / 0.78f : (1.0f - fr) / 0.22f;
		prof = prof * prof * (3 - 2 * prof);
		float amp = 3.0f + 9.0f * (0.5f + 0.5f * fbm(x / 1400.0f + 9, z / 1400.0f - 4, 3));
		hb[i] += ze[i] * amp * prof + ze[i] * 1.5f * fbm(x / 60.0f, z / 60.0f, 2);
	}
	// rives naturelles : chaque lac s'étend sur le relief détaillé tant qu'on reste sous son niveau
	{
		int *qq = malloc(sizeof(int) * NN);
		uint8_t *seen = calloc((size_t)NN, 1);
		int qh = 0, qt = 0;
		float *dl0 = malloc(sizeof(float) * NN);
		uint8_t *notl = malloc(NN);
		for (int i = 0; i < NN; i++) notl[i] = !lakem[i];
		chamfer(notl, dl0, N, DXB);       // distance au lac de l'étape A
		free(notl);
		for (int i = 0; i < NN; i++) if (lakem[i] && hb[i] < water[i]) { seen[i] = 1; qq[qt++] = i; }
		while (qh < qt) {
			int c = qq[qh++]; int cx = c % N, cy = c / N;
			for (int d = 0; d < 4; d++) {
				int x = cx + DX8[d], y = cy + DY8[d];
				if (x < 1 || y < 1 || x >= N - 1 || y >= N - 1) continue;
				int n = y * N + x;
				if (seen[n] || lb[n] <= 0 || dl0[n] > 150.0f) continue;
				if (hb[n] < water[c] - 0.05f) { seen[n] = 1; water[n] = water[c]; lakem[n] = 1; qq[qt++] = n; }
			}
		}
		for (int i = 0; i < NN; i++) if (lakem[i] && hb[i] >= water[i] + 0.3f) { lakem[i] = 0; water[i] = -1000.0f; }
		free(qq); free(seen); free(dl0);
	}
	// fonds des lacs : plus profonds loin des rives
	float *dl = malloc(sizeof(float) * NN);
	chamfer(lakem, dl, N, DXB);
	for (int i = 0; i < NN; i++) if (lakem[i]) {
		float bed = water[i] - fminf(16.0f, 0.6f + dl[i] * 0.05f);
		if (hb[i] > bed) hb[i] = bed;
	}
	// rivières : lissées, méandres en plaine, ré-échantillonnées tous les 6 m, niveau qui ne remonte jamais
	FILE *fr; { char p2[1024]; snprintf(p2, sizeof p2, "%s/rivieres.txt", out); fr = fopen(p2, "w"); }
	RNode *buf = malloc(sizeof(RNode) * 600000), *tmp = malloc(sizeof(RNode) * 600000);
	float *offx = malloc(sizeof(float) * 600000), *offz = malloc(sizeof(float) * 600000);
	float *posx = malloc(sizeof(float) * NAA * NAA), *posz = malloc(sizeof(float) * NAA * NAA);
	uint8_t *posok = calloc((size_t)NAA * NAA, 1);
	int nriv = 0;
	RNode *big = malloc(sizeof(RNode) * 400000); int nbig = 0; int *bigr = malloc(sizeof(int) * 400000);
	for (int p = 0; p < np; p++) {
		int a0 = pstart[p], n0 = pstart[p + 1] - a0;
		if (n0 < 2) continue;
		if (n0 * 8 > 590000) n0 = 590000 / 8;
		int n = 0;
		for (int k = 0; k < n0; k++) {
			int c = pcell[a0 + k];
			buf[n].x = ((c % NAA) + 0.5f) * DXA; buf[n].z = ((c / NAA) + 0.5f) * DXA;
			buf[n].w = F[c]; buf[n].a = A[c]; n++;
		}
		int endc = pcell[a0 + n0 - 1];
		int fixed_end = 0;
		if (ppar[p] >= 0 && posok[endc]) { buf[n - 1].x = posx[endc]; buf[n - 1].z = posz[endc]; fixed_end = 1; }
		for (int pass = 0; pass < 3; pass++) {       // Chaikin
			int m = 0; tmp[m++] = buf[0];
			for (int k = 0; k + 1 < n; k++) {
				RNode A0 = buf[k], B0 = buf[k + 1];
				RNode q1 = {A0.x * 0.75f + B0.x * 0.25f, A0.z * 0.75f + B0.z * 0.25f, A0.w * 0.75f + B0.w * 0.25f, A0.a * 0.75f + B0.a * 0.25f};
				RNode q2 = {A0.x * 0.25f + B0.x * 0.75f, A0.z * 0.25f + B0.z * 0.75f, A0.w * 0.25f + B0.w * 0.75f, A0.a * 0.25f + B0.a * 0.75f};
				tmp[m++] = q1; tmp[m++] = q2;
			}
			tmp[m++] = buf[n - 1];
			memcpy(buf, tmp, sizeof(RNode) * m); n = m;
		}
		// ré-échantillonnage tous les 6 m
		int m = 0; float acc = 0; tmp[m++] = buf[0];
		for (int k = 1; k < n; k++) {
			float sx = buf[k].x - buf[k - 1].x, sz = buf[k].z - buf[k - 1].z, L = sqrtf(sx * sx + sz * sz);
			acc += L;
			if (acc >= 6.0f || k == n - 1) { tmp[m++] = buf[k]; acc = 0; }
		}
		for (int k = 1; k < m; k++) if (tmp[k].w > tmp[k - 1].w - 0.002f) tmp[k].w = tmp[k - 1].w - 0.002f;
		// méandres : décalage le long de la normale, seulement là où la pente est faible
		float sacc = 0, ph = (float)(p % 97) * 13.7f;
		for (int k = 0; k < m; k++) {
			int k0 = k > 8 ? k - 8 : 0, k1 = k + 8 < m ? k + 8 : m - 1;
			float tx = tmp[k1].x - tmp[k0].x, tz = tmp[k1].z - tmp[k0].z, tl = sqrtf(tx * tx + tz * tz) + 1e-6f;
			float slope = (tmp[k0].w - tmp[k1].w) / tl;
			float wd = river_width(tmp[k].a);
			float flat = smooth01(0.008f, 0.0015f, slope);
			if (k > 0) { float sx = tmp[k].x - tmp[k - 1].x, sz = tmp[k].z - tmp[k - 1].z; sacc += sqrtf(sx * sx + sz * sz); }
			float lam = 14.0f * wd + 150.0f;
			float amp = flat * fminf(2.0f * wd + 22.0f, 120.0f);
			float o = amp * 1.5f * (perlin(sacc / lam + ph, ph * 0.37f) + 0.35f * perlin(sacc / (lam * 0.45f) - ph, 3.1f + ph));
			float dist_end = 0; // distance à l'extrémité aval
			offx[k] = -tz / tl * o; offz[k] = tx / tl * o;
			(void)dist_end;
		}
		// raccord : rien au début ni à l'extrémité aval (embouchure, confluent)
		{
			float L = 0;
			for (int k = m - 1; k >= 0; k--) {
				if (k < m - 1) { float sx = tmp[k + 1].x - tmp[k].x, sz = tmp[k + 1].z - tmp[k].z; L += sqrtf(sx * sx + sz * sz); }
				float tpe = smooth01(0.0f, 160.0f, L);
				offx[k] *= tpe; offz[k] *= tpe;
			}
			L = 0;
			for (int k = 0; k < m; k++) {
				if (k > 0) { float sx = tmp[k].x - tmp[k - 1].x, sz = tmp[k].z - tmp[k - 1].z; L += sqrtf(sx * sx + sz * sz); }
				float tps = smooth01(0.0f, 120.0f, L);
				offx[k] *= tps; offz[k] *= tps;
			}
		}
		for (int k = 0; k < m; k++) { tmp[k].x += offx[k]; tmp[k].z += offz[k]; }
		// le niveau suit le sol détaillé : jamais au-dessus du fond du vallon (pas de rivière suspendue)
		for (int k = 0; k < m; k++) {
			float fx = tmp[k].x / DXB, fz = tmp[k].z / DXB;
			int ix = (int)fx, iz = (int)fz;
			if (ix < 1 || iz < 1 || ix >= N - 2 || iz >= N - 2) continue;
			float lo = 1e9f;
			for (int dz = -1; dz <= 1; dz++) for (int dx = -1; dx <= 1; dx++) lo = fminf(lo, hb[(iz + dz) * N + ix + dx]);
			if (!lakem[iz * N + ix] && tmp[k].w - 0.35f > lo + 0.05f) tmp[k].w = lo + 0.40f;
		}
		for (int k = 1; k < m; k++) if (tmp[k].w > tmp[k - 1].w - 0.002f) tmp[k].w = tmp[k - 1].w - 0.002f;
		(void)fixed_end;
		// positions décalées des cases A de ce chemin (pour raccorder les affluents)
		for (int k = 0; k < n0; k++) {
			int c = pcell[a0 + k];
			float cxp = ((c % NAA) + 0.5f) * DXA, czp = ((c / NAA) + 0.5f) * DXA, bd = 1e18f; int bk = 0;
			int s0 = (int)((float)k / n0 * m) - 60, s1 = s0 + 120;
			if (s0 < 0) s0 = 0;
			if (s1 > m) s1 = m;
			for (int j = s0; j < s1; j++) { float ddx = tmp[j].x - offx[j] - cxp, ddz = tmp[j].z - offz[j] - czp, d2 = ddx * ddx + ddz * ddz; if (d2 < bd) { bd = d2; bk = j; } }
			if (!posok[c]) { posx[c] = tmp[bk].x; posz[c] = tmp[bk].z; posok[c] = 1; }
		}
		fprintf(fr, "R");
		for (int k = 0; k < m; k++) {
			float wdt = river_width(tmp[k].a);
			float lvl = tmp[k].w - 0.35f;
			fprintf(fr, " %.1f %.1f %.2f %.1f %.2f", tmp[k].x, tmp[k].z, lvl, wdt, tmp[k].a);
			if (wdt > 14.0f && nbig < 400000) { bigr[nbig] = p; big[nbig++] = (RNode){tmp[k].x, tmp[k].z, lvl, wdt}; }
			// lit creusé (disque) et berges relevées là où le terrain est plus bas que l'eau
			float dep = 0.5f + 0.05f * wdt, r = wdt * 0.5f + 7.0f;
			int R = (int)ceilf(r / DXB) + 1;
			int cx = (int)(tmp[k].x / DXB), cy = (int)(tmp[k].z / DXB);
			for (int y = -R; y <= R; y++) for (int x = -R; x <= R; x++) {
				int px = cx + x, py = cy + y;
				if (px < 0 || py < 0 || px >= N || py >= N) continue;
				int ii = py * N + px;
				if (lakem[ii] || lb[ii] <= 0) continue;
				float ddx = px * DXB - tmp[k].x, ddz = py * DXB - tmp[k].z, d = sqrtf(ddx * ddx + ddz * ddz);
				if (d > r) continue;
				float kk = d / (wdt * 0.5f);
				if (kk < 1.0f) {
					float bed = lvl - dep * (1.0f - kk * kk * 0.75f);
					if (bed < hb[ii]) hb[ii] = bed;
					if (water[ii] < lvl) water[ii] = lvl;
				} else {
					float bank = lvl + 0.1f + (d - wdt * 0.5f) * 0.3f;
					if (bank < hb[ii]) hb[ii] = bank;
					float lev = lvl + 0.15f + (d - wdt * 0.5f) * 0.05f;
					if (hb[ii] < lev && d < wdt * 0.5f + 3.0f) hb[ii] = lev;
				}
			}
		}
		fprintf(fr, "\n"); nriv++;
	}
	fclose(fr);
	// canyon Écarlate : la rivière a percé le plateau ; parois en gradins (bancs durs), canyons latéraux secs
	{
		// la rivière du canyon : celle qui a le plus de nœuds dans le plateau
		int *cnt = calloc((size_t)np + 1, sizeof(int));
		for (int k = 0; k < nbig; k++) { int ix = (int)(big[k].x / DXB), iz = (int)(big[k].z / DXB); if (ix >= 0 && iz >= 0 && ix < N && iz < N && zc[iz * N + ix] > 0.6f) cnt[bigr[k]]++; }
		int mr = -1, mc = 0; for (int k = 0; k < np; k++) if (cnt[k] > mc) { mc = cnt[k]; mr = k; }
		free(cnt);
		int m0 = -1, m1 = -1;
		for (int k = 0; k < nbig; k++) if (bigr[k] == mr) { if (m0 < 0) m0 = k; m1 = k + 1; }
		fprintf(stderr, "canyon : rivière %d, %d nœuds dans le plateau\n", mr, mc);
		typedef struct { float x[80], z[80]; int n; float lev, top, x0, x1, z0, z1, w0; } Side;
		Side *sd = calloc(64, sizeof(Side)); int ns = 0;
		Rng rr = {(uint64_t)seed * 7919ull + 17};
		float acc = 0, next = 250.0f + rnd(&rr) * 300.0f; int sgn = 1;
		for (int k = m0 + 6; m0 >= 0 && k < m1 - 6 && ns < 60; k++) {
			float sx = big[k].x - big[k - 1].x, sz = big[k].z - big[k - 1].z; acc += sqrtf(sx * sx + sz * sz);
			int ix = (int)(big[k].x / DXB), iz = (int)(big[k].z / DXB);
			if (zc[iz * N + ix] < 0.7f || acc < next) continue;
			for (int br = 0; br < 2 && ns < 60; br++) {
				float tx = big[k + 5].x - big[k - 5].x, tz = big[k + 5].z - big[k - 5].z, tl = sqrtf(tx * tx + tz * tz) + 1e-6f;
				float ang = atan2f(tx / tl * sgn, -tz / tl * sgn) + (rnd(&rr) - 0.5f) * 0.9f;
				ang = atan2f(sinf(ang), cosf(ang));
				Side *S = &sd[ns];
				float x = big[k].x, z = big[k].z, L = (br ? 500.0f : 800.0f) + rnd(&rr) * (br ? 700.0f : 1500.0f);
				S->n = 0; S->lev = big[k].w; S->w0 = br ? 0.6f : 1.0f;
				if (br) { int j = sd[ns - 1].n / 2; x = sd[ns - 1].x[j]; z = sd[ns - 1].z[j]; S->lev = sd[ns - 1].lev + 25.0f;
					float a0 = atan2f(sd[ns - 1].z[j + 1] - sd[ns - 1].z[j], sd[ns - 1].x[j + 1] - sd[ns - 1].x[j]);
					ang = a0 + (rnd(&rr) < 0.5f ? 0.9f : -0.9f); }
				for (float l = 0; l < L && S->n < 80; l += 45.0f) {
					int px = (int)(x / DXB), pz = (int)(z / DXB);
					if (px < 1 || pz < 1 || px >= N - 1 || pz >= N - 1 || zc[pz * N + px] < 0.55f) break;
					S->x[S->n] = x; S->z[S->n] = z; S->n++;
					ang += (rnd(&rr) - 0.5f) * 0.45f;
					x += cosf(ang) * 45.0f; z += sinf(ang) * 45.0f;
				}
				if (S->n < 6) { if (br) break; else continue; }
				S->x0 = S->x1 = S->x[0]; S->z0 = S->z1 = S->z[0];
				for (int q = 0; q < S->n; q++) { S->x0 = fminf(S->x0, S->x[q]); S->x1 = fmaxf(S->x1, S->x[q]); S->z0 = fminf(S->z0, S->z[q]); S->z1 = fmaxf(S->z1, S->z[q]); }
				{ int px = (int)(S->x[S->n - 1] / DXB), pz = (int)(S->z[S->n - 1] / DXB); S->top = hb[pz * N + px]; }
				ns++;
				if (br == 0 && rnd(&rr) > 0.65f) break;
			}
			sgn = -sgn; acc = 0; next = 320.0f + rnd(&rr) * 420.0f;
		}
		fprintf(stderr, "canyon : %d canyons latéraux\n", ns);
		float *hn = malloc(sizeof(float) * NN);
		memcpy(hn, hb, sizeof(float) * NN);
		#pragma omp parallel for schedule(dynamic, 16)
		for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) {
			int i = y * N + x;
			if (zc[i] <= 0.02f || lakem[i] || lb[i] <= 0 || m0 < 0) continue;
			float wx = x * DXB, wz = y * DXB;
			float top = hb[i], best = top;
			float wn = 1.0f + 0.32f * fbm(wx / 260.0f, wz / 260.0f, 3) + 0.12f * fbm(wx / 70.0f, wz / 70.0f, 2);
			// gorge principale
			float bd = 1e18f; int bk = -1;
			for (int k = m0; k < m1; k += 2) { float ddx = big[k].x - wx, ddz = big[k].z - wz, d2 = ddx * ddx + ddz * ddz; if (d2 < bd) { bd = d2; bk = k; } }
			if (bk >= 0 && bd < 700.0f * 700.0f) {
				float d = sqrtf(bd) * wn, flo = big[bk].w - 0.8f;
				float W = 560.0f, f0 = big[bk].a * 0.5f + 30.0f;
				float t = (d - f0) / (W - f0);
				if (t < 1.0f) {
					float st = t < 0 ? 0 : t, kf = st * 7.0f, ki = floorf(kf), fr2 = kf - ki;
					float prof = (ki + smooth01(0.0f, 0.28f, fr2)) / 7.0f;
					float hc = flo + (top - flo) * prof;
					if (hc < best) best = hc;
				}
			}
			for (int q = 0; q < ns; q++) {
				Side *S = &sd[q];
				float W0 = 240.0f * S->w0;
				if (wx < S->x0 - W0 || wx > S->x1 + W0 || wz < S->z0 - W0 || wz > S->z1 + W0) continue;
				float dmin = 1e18f; int qk = 0;
				for (int k = 0; k < S->n; k++) { float ddx = S->x[k] - wx, ddz = S->z[k] - wz, d2 = ddx * ddx + ddz * ddz; if (d2 < dmin) { dmin = d2; qk = k; } }
				float tt = (float)qk / (S->n - 1);
				float d = sqrtf(dmin) * wn;
				float W = W0 * powf(1.0f - 0.85f * tt, 1.3f) + 25.0f, f0 = 14.0f * (1.0f - tt) + 4.0f;
				float t = (d - f0) / (W - f0);
				if (t >= 1.0f) continue;
				float st = t < 0 ? 0 : t, kf = st * 5.0f, ki = floorf(kf), fr2 = kf - ki;
				float prof = (ki + smooth01(0.0f, 0.3f, fr2)) / 5.0f;
				float flo = S->lev + 1.0f + (S->top - 30.0f - S->lev) * powf(tt, 1.4f) * 0.9f;
				float hc = flo + (top - flo) * prof;
				if (hc < best) best = hc;
			}
			hn[i] = best;
		}
		memcpy(hb, hn, sizeof(float) * NN);
		free(hn); free(sd);
	}
	// étangs dessinés : cuvette, niveau sous le bord
	for (int e = 0; e < NETANGS; e++) {
		float cx = ETANGS[e][0] * WORLD, cz = ETANGS[e][1] * WORLD, r = ETANGS[e][2] * WORLD;
		int R = (int)(r * 1.5f / DXB) + 2, ix = (int)(cx / DXB), iz = (int)(cz / DXB);
		float rim = 1e9f;
		for (int k = 0; k < 64; k++) {
			float a = k * 6.2831853f / 64;
			int x = (int)((cx + cosf(a) * r * 1.15f) / DXB), y = (int)((cz + sinf(a) * r * 1.15f) / DXB);
			if (x >= 0 && y >= 0 && x < N && y < N) rim = fminf(rim, hb[y * N + x]);
		}
		float lvl = rim - 0.4f;
		for (int y = iz - R; y <= iz + R; y++) for (int x = ix - R; x <= ix + R; x++) {
			if (x < 0 || y < 0 || x >= N || y >= N) continue;
			int i = y * N + x;
			float dx = x * DXB - cx, dz = y * DXB - cz, th = atan2f(dz, dx);
			float d = sqrtf(dx * dx + dz * dz) / (r * (1.0f + 0.45f * fbm(cosf(th) * 2.5f + e * 3, sinf(th) * 2.5f - e, 4)) * (1.0f + 0.35f * cosf(2.0f * (th - e * 0.7f))));
			if (d < 1.0f) {
				float bed = lvl - 0.3f - 3.5f * (1.0f - d * d);
				if (hb[i] > bed) hb[i] = bed;
				water[i] = lvl; lakem[i] = 1;
			} else if (d < 1.5f) {
				float bank = lvl + 0.15f + (d - 1.0f) * r * 0.08f;
				if (hb[i] > bank) hb[i] = hb[i] * 0.6f + bank * 0.4f;
				if (hb[i] < lvl + 0.1f) hb[i] = lvl + 0.1f;
			}
		}
	}
	// petites cuvettes restantes : comblées (exutoires : mer, lacs, rivières)
	float *Fb = malloc(sizeof(float) * NN), *Ab = malloc(sizeof(float) * NN);
	int *stb = malloc(sizeof(int) * NN), *rb = malloc(sizeof(int) * NN);
	uint8_t *visb = malloc(NN), *outb = malloc(NN);
	for (int i = 0; i < NN; i++) outb[i] = hb[i] <= 0.0f || water[i] > -999.0f;
	Heap hb2 = {malloc(sizeof(float) * NN), malloc(sizeof(int) * NN), 0};
	flood(N, hb, outb, Fb, stb, rb, visb, &hb2, 1e-4f);
	int nfill = 0;
	for (int i = 0; i < NN; i++) if (!outb[i] && Fb[i] > hb[i] + 0.01f && ze[i] < 0.3f) { hb[i] = Fb[i]; nfill++; }
	drainage(N, stb, rb, Ab, DXB * DXB / 1e6f);
	FILE *fl; { char p2[1024]; snprintf(p2, sizeof p2, "%s/lacs.txt", out); fl = fopen(p2, "w"); }
	for (int k = 0; k < nl; k++) fprintf(fl, "%d %.2f\n", k + 1, lake_lvl[k]);
	fclose(fl);
	save(out, "hauteur.f32", hb, sizeof(float) * NN);
	save(out, "lacs.u8", lakem, (size_t)NN);
	{
		float *zo = malloc(sizeof(float) * NAA * NAA * 3);
		for (int i = 0; i < NAA * NAA; i++) { float u = ((i % NAA) + 0.5f) / NAA, v = ((i / NAA) + 0.5f) / NAA;
			zo[i * 3] = ZD[i]; zo[i * 3 + 1] = zone_erg(u, v); zo[i * 3 + 2] = ZC[i]; }
		save(out, "zones_a.f32", zo, sizeof(float) * NAA * NAA * 3);
	}
	save(out, "eau.f32", water, sizeof(float) * NN);
	save(out, "aire.f32", Ab, sizeof(float) * NN);
	fprintf(stderr, "fini : %d lacs, %d rivières, %d cases comblées (%.1f s)\n", nl, nriv, nfill, omp_get_wtime() - t0);
	return 0;
}
