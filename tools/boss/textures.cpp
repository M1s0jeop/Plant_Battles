// Makes every boss effect picture from maths. Build and run: clang++ -O2 textures.cpp -lz -o /tmp/tex && /tmp/tex ../../assets/bossfx [only these names]
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <functional>
#include <string>
#include <vector>
#include <zlib.h>
#include <algorithm>
using namespace std;
struct P { double r, g, b, a; };
static double cl(double x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
static double ss(double a, double b, double x) { x = cl((x - a) / (b - a)); return x * x * (3 - 2 * x); }
static double mix(double a, double b, double t) { return a + (b - a) * t; }
static double rnd(int x, int y) { unsigned h = x * 374761393u + y * 668265263u; h = (h ^ (h >> 13)) * 1274126177u; return ((h ^ (h >> 16)) & 0xffffff) / 16777215.0; }
static double noise(double x, double y, int wx = 0, int wy = 0) { // wx, wy: repeat after this many cells
	int ix = floor(x), iy = floor(y); double fx = x - ix, fy = y - iy; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy);
	auto h = [&](int a, int b) { if (wx) a = ((a % wx) + wx) % wx; if (wy) b = ((b % wy) + wy) % wy; return rnd(a, b); };
	return mix(mix(h(ix, iy), h(ix + 1, iy), fx), mix(h(ix, iy + 1), h(ix + 1, iy + 1), fx), fy);
}
static double fbm(double x, double y, int o, int wx = 0, int wy = 0) { double s = 0, a = .5, t = 0; for (int i = 0; i < o; i++) { s += a * noise(x + i * 0, y, wx, wy); t += a; x *= 2; y *= 2; wx *= 2; wy *= 2; a *= .5; } return s / t; }
static void be(vector<unsigned char>& v, unsigned x) { for (int i = 3; i >= 0; i--) v.push_back(x >> (i * 8)); }
static void chunk(FILE* f, const char* t, vector<unsigned char> d) { vector<unsigned char> l; be(l, d.size()); fwrite(l.data(), 1, 4, f); vector<unsigned char> b(t, t + 4); b.insert(b.end(), d.begin(), d.end()); fwrite(b.data(), 1, b.size(), f); vector<unsigned char> c; be(c, crc32(0, b.data(), b.size())); fwrite(c.data(), 1, 4, f); }
static string dir; static vector<string> only;
static void make(const char* name, int w, int h, function<P(double, double)> fn, int aa = 2) { // u, v run from -1 to 1
	if (!only.empty() && find(only.begin(), only.end(), string(name)) == only.end()) return;
	vector<unsigned char> raw; raw.reserve((w * 4 + 1) * h);
	for (int y = 0; y < h; y++) { raw.push_back(0); for (int x = 0; x < w; x++) {
		P s{0, 0, 0, 0};
		for (int i = 0; i < aa; i++) for (int j = 0; j < aa; j++) { P p = fn((x + (i + .5) / aa) / w * 2 - 1, (y + (j + .5) / aa) / h * 2 - 1); p.a = cl(p.a); s.r += cl(p.r) * p.a; s.g += cl(p.g) * p.a; s.b += cl(p.b) * p.a; s.a += p.a; }
		double a = s.a; if (a > 0) { s.r /= a; s.g /= a; s.b /= a; } else s.r = s.g = s.b = 1;
		for (double c : { s.r, s.g, s.b, a / (aa * aa) }) raw.push_back((unsigned char)(cl(c) * 255 + .5));
	} }
	uLongf n = compressBound(raw.size()); vector<unsigned char> z(n); compress2(z.data(), &n, raw.data(), raw.size(), 9); z.resize(n);
	FILE* f = fopen((dir + "/" + name + ".png").c_str(), "wb"); fwrite("\x89PNG\r\n\x1a\n", 1, 8, f);
	vector<unsigned char> hd; be(hd, w); be(hd, h); for (int c : { 8, 6, 0, 0, 0 }) hd.push_back(c);
	chunk(f, "IHDR", hd); chunk(f, "IDAT", z); chunk(f, "IEND", {}); fclose(f); printf("%s %dx%d\n", name, w, h);
}
int main(int c, char** v) {
	dir = v[1]; for (int i = 2; i < c; i++) only.push_back(v[i]);
	const double PI = M_PI;
	auto white = [](double a) { return P{1, 1, 1, a}; };
	make("glow", 256, 256, [&](double x, double y) { double r = hypot(x, y); return white(pow(cl(1 - r), 2.2)); });
	make("flare", 512, 512, [&](double x, double y) { double r = hypot(x, y); double a = pow(cl(1 - r), 6) + .9 * exp(-fabs(y) * 70) * pow(cl(1 - fabs(x)), 2.5) + .9 * exp(-fabs(x) * 70) * pow(cl(1 - fabs(y)), 2.5) + exp(-r * 22); return white(a); });
	make("streak", 128, 512, [&](double x, double y) { double w = .75 * pow(cl(1 - fabs(y)), .8); return white(w > 0 ? pow(cl(1 - fabs(x) / w), 1.6) * ss(0, .5, 1 - fabs(y)) : 0); });
	make("smoke", 512, 512, [&](double x, double y) { double r = hypot(x, y); double n = fbm(x * 2.2 + 9, y * 2.2 + 3, 5), m = fbm(x * 5 + n * 3, y * 5 + 20, 4); return white(ss(1, .15, r + (n - .5) * 1.1) * ss(1, .8, r) * (.35 + .75 * m)); });
	make("ring", 512, 512, [&](double x, double y) { double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double n = fbm(a * 24, r * 5, 4, 24); double d = r - .84; return white((d > 0 ? exp(-d * d * 900) : exp(-d * d * 60) * (.35 + .9 * n)) * ss(1, .97, r)); });
	// the glowing disc around the black hole: fast streaks wound around the middle, white hot inside
	make("disc", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double t = a + .55 / (r + .15);
		double n = fbm(t * 10, r * 26, 5, 10), k = fbm(t * 5 + 3, r * 9 + 7, 3, 5);
		double e = ss(.26, .33, r) * pow(cl((1 - r) / .7), 1.7); double s = pow(cl((n - .28) / .5), 1.5) * (.45 + k * .9);
		double hot = ss(.62, .3, r); double al = e * (s * 1.7 + hot * .75);
		return P{ mix(.55, 1, cl(hot + s * .5)), mix(.25, .97, cl(hot * 1.1 + s * .25)), 1, al }; });
	// spiral galaxy: arms of dust and thousands of stars
	make("galaxy", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y), a = atan2(y, x); double arm = pow(.5 + .5 * cos(2 * (a + 3.4 * log(r + .08))), 2.2);
		double n = fbm(x * 5 + 5, y * 5 + 9, 5); double core = exp(-r * r * 40); double dust = arm * n * 1.6 * exp(-r * 2.1) * ss(1, .72, r);
		double st = 0; for (int q = 0; q < 3; q++) { double g = 38 << q; int ix = floor((x + 1) * g), iy = floor((y + 1) * g); double h = rnd(ix + q * 999, iy + 77); double want = (arm * .5 + .06) * exp(-r * 1.4); if (h < want) { double cx = (ix + .3 + .4 * rnd(ix, iy + q)) / g - 1, cy = (iy + .3 + .4 * rnd(iy, ix + q)) / g - 1; double d = hypot(x - cx, y - cy) * g; st += exp(-d * d * 14) * (.4 + 1.2 * rnd(ix + 5, iy)); } }
		st *= ss(1, .8, r); double al = core * 1.2 + dust + st; double w = cl(core * 1.5 + st);
		double warm = cl(1.2 - r * 2.2);
		return P{ mix(mix(.35, 1, warm * .8), 1, w), mix(mix(.42, .74, warm * .7), 1, w), mix(mix(1, .72, warm * .6), 1, w), al }; });
	// ink swirl for the impact frame: black and white bands sucked into one point
	auto swirl = [&](double x, double y) { double r = hypot(x, y); double a = atan2(y, x); double n = fbm(x * 1.7 + 4, y * 1.7 + 8, 2) - .5; double wob = n * 2.6 * ss(.06, .75, r); double t = a * 13 + 6.5 * pow(r, .62) * 2.2 + wob * 4.5; double thick = .15 + .5 * sin(a * 3 + r * 4 + 1); double b = sin(t) + thick * .55; double e = .16 / (.25 + r * 2); return ss(-e, e, b); };
	make("ink", 1024, 1024, [&](double x, double y) { double k = swirl(x, y); return P{ mix(.05, 1, k), mix(.03, .985, k), mix(.11, .97, k), 1 }; });
	// speed lines around a clear middle
	make("rush", 1024, 1024, [&](double x, double y) { double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double n = noise(a * 150, 3, 150), m = noise(a * 60, 9, 60); double l = pow(n, 5) * 1.6 + pow(m, 7) * 1.4; return white(l * ss(.42 + .3 * m, 1.25, r)); });
	// ribbon: a wisp of light, repeats along v
	make("ribbon", 256, 512, [&](double x, double y) { double vv = (y + 1) / 2; double n = fbm((x + 1) * 5, vv * 4, 4, 0, 4), m = fbm((x + 1) * 14 + 3, vv * 3, 3, 0, 3); double c = exp(-pow((x + (n - .5) * .5) * 4.5, 2)); double e = pow(cl(1 - fabs(x)), 1.5); return white(c * .85 + e * pow(m, 2.2) * 2.2); });
	make("bolt", 256, 1024, [&](double x, double y) { double vv = (y + 1) / 2; double p = (fbm(vv * 8 + 2, 5, 5, 0) - .5) * 1.5 * sin(vv * PI), q = (fbm(vv * 14 + 40, 15, 4, 0) - .5) * 1.7 * sin(vv * PI); return white(exp(-fabs(x - p) * 34) * 1.2 + exp(-fabs(x - p) * 7) * .4 + .55 * exp(-fabs(x - q) * 45)); });
	// snowflake sigil
	auto flake = [&](double x, double y, double wd) { double r = hypot(x, y), a = atan2(y, x); a = fmod(a + 4 * PI, PI / 3); if (a > PI / 6) a = PI / 3 - a; double X = r * cos(a), Y = r * sin(a); double d = 9; auto seg = [&](double ax, double ay, double bx, double by, double w) { double t = cl(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / (pow(bx - ax, 2) + pow(by - ay, 2))); d = min(d, hypot(X - ax - t * (bx - ax), Y - ay - t * (by - ay)) - w); }; seg(0, 0, .86, 0, wd); for (double k : { .3, .5, .68 }) { double l = k == .5 ? .26 : .16; seg(k, 0, k + l * .5, l * .87, wd * .8); } seg(.2, 0, .2 * .866 * .866, .2 * .866 * .5, wd * .8); return d; };
	make("sigil", 1024, 1024, [&](double x, double y) { double r = hypot(x, y); double d = flake(x, y, .008); d = min(d, fabs(r - .92) - .006); d = min(d, fabs(r - .97) - .003); d = min(d, fabs(r - .44) - .004); double ang = atan2(y, x); double tick = fabs(r - .945) < .015 && fmod(ang + 4 * PI, PI / 36) < .035 ? 0 : 1; d = min(d, tick * .5); return white(ss(.004, -.002, d) + .55 * exp(-max(d, 0.) * 45)); });
	make("flake", 256, 256, [&](double x, double y) { double d = flake(x * 1.1, y * 1.1, .035); return white(ss(.02, -.01, d) + .25 * exp(-max(d, 0.) * 14) * ss(1, .7, hypot(x, y))); });
	// rune circle for the void: broken rings and glyph strokes
	make("runes", 1024, 1024, [&](double x, double y) { double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double d = min(fabs(r - .95) - .006, min(fabs(r - .74) - .005, fabs(r - .5) - .004)); if (rnd(int(a * 40), 3) < .22 && r < .9) d = max(d, .02);
		if (r > .77 && r < .92) { double g = a * 28; int i = floor(g); double u = (g - i - .5) * 2, w = (r - .845) / .06; if (fabs(u) < .62 && fabs(w) < 1) { double gd = 9; double cx = u / .62; for (int k = 0; k < 4; k++) { double x1 = rnd(i, k) < .5 ? -.8 : rnd(i + 9, k) < .5 ? 0 : .8, y1 = (k & 1) ? -.9 : .9, x2 = rnd(i + 31, k) < .5 ? .8 : 0, y2 = rnd(i + 57, k) < .5 ? 0 : -y1; double t = cl(((cx - x1) * (x2 - x1) + (w - y1) * (y2 - y1)) / (pow(x2 - x1, 2) + pow(y2 - y1, 2) + 1e-6)); gd = min(gd, hypot(cx - x1 - t * (x2 - x1), w - y1 - t * (y2 - y1))); } d = min(d, gd * .06 - .008); } }
		if (r < .74 && r > .16) { double sp = fmod(a * 7 + 1.5 * log(r) + 40, 1.); d = min(d, fabs(sp - .5) * r * 2 * PI / 7 * .55 - .006 * ss(.16, .5, r)); }
		d = min(d, fabs(r - .16) - .005);
		return white(ss(.004, -.002, d) + .5 * exp(-max(d, 0.) * 48)); });
	// frost creeping in from the screen edges
	make("frost", 1024, 1024, [&](double x, double y) { double e = max(fabs(x), fabs(y)); double e2 = pow(pow(fabs(x), 5) + pow(fabs(y), 5), .2); double b = 9; double px = x * 9, py = y * 9; int ix = floor(px), iy = floor(py); double b2 = 9; for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) { double cx = ix + i + rnd(ix + i, iy + j), cy = iy + j + rnd(iy + j + 9, ix + i); double d = hypot(px - cx, py - cy); if (d < b) { b2 = b; b = d; } else b2 = min(b2, d); }
		double line = exp(-(b2 - b) * 16), n = fbm(x * 7, y * 7 + 30, 5); double m = ss(.62, 1.08, e2 + (n - .5) * .5); return P{ mix(.72, 1, line), mix(.9, 1, line), 1, m * (.45 + .55 * line + .3 * n) + ss(.93, 1.05, e) * .3 }; });
	make("veil", 512, 512, [&](double x, double y) { double e = pow(pow(fabs(x), 3) + pow(fabs(y), 3), .333); double n = fbm(x * 3 + 7, y * 3, 5); return white(ss(.45, 1.15, e + (n - .5) * .55)); });
	// ---- for the films (BossStage): everything white, tinted in the game
	// strand: a band of many fine threads of light, repeats along v
	make("strand", 256, 1024, [&](double x, double y) {
		double vv = (y + 1) / 2, u = (x + 1) / 2, a = 0;
		for (int q = 0; q < 3; q++) { double g = q == 0 ? 7 : q == 1 ? 13 : 23; double sway = (noise(vv * 3, q * 9 + 2, 3) - .5) * .9; double p = u * g + sway; int i = floor(p); double d = fabs(p - i - .5) * 2;
			double on = ss(.42, .8, noise(vv * (q == 2 ? 9 : 5) + i * 7, i + q * 31, q == 2 ? 9 : 5)); on = noise(vv * (q == 2 ? 9 : 5), i * 3.7 + q * 31, q == 2 ? 9 : 5); on = ss(.34, .85, on);
			a += pow(cl(1 - d), q == 0 ? 2.2 : 1.8) * on * (q == 0 ? .75 : q == 1 ? .7 : .55) * (.45 + .55 * rnd(i, q + 5)); }
		a += .10 * fbm(u * 3, vv * 4, 3, 0, 4);
		return white(a * ss(1, .62, fabs(x))); });
	// horizon: a line of light with a soft glow above and below, the same all along v
	make("horizon", 256, 32, [&](double x, double) { double d = fabs(x); return white(.95 * exp(-d * 46) + .42 * exp(-d * 9) + .16 * pow(cl(1 - d), 2)); });
	// nebula: thin torn clouds
	make("nebula", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y); double wx = fbm(x * 1.6 + 3, y * 1.6 + 8, 5) - .5, wy = fbm(x * 1.6 + 21, y * 1.6 + 5, 5) - .5;
		double n = fbm(x * 2.1 + wx * 3.4 + 11, y * 2.1 + wy * 3.4 + 17, 6), m = fbm(x * 4.4 + wy * 4 + 2, y * 4.4 - wx * 4 + 31, 5);
		double ridge = 1 - fabs(fbm(x * 2.6 + wx * 5 + 40, y * 2.6 + wy * 5 + 4, 5) - .5) * 5; double d = cl((n - .44) * 3.4) * (.35 + .9 * m) + .5 * pow(cl(ridge), 3) * cl((n - .38) * 3);
		return white(d * ss(1, .45, r)); });
	// puff: one billow of a big cloud, soft, with its own shadows
	auto bil = [&](double x, double y) { double s = 0, a = .55, t = 0; x += (fbm(x * 1.3 + 7, y * 1.3 + 2, 3) - .5) * .5; for (int i = 0; i < 5; i++) { double n = 0; int gx = floor(x), gy = floor(y); double best = 9; for (int j = -1; j < 2; j++) for (int k = -1; k < 2; k++) { double px = gx + j + rnd(gx + j + i * 57, gy + k), py = gy + k + rnd(gx + j, gy + k + i * 91 + 7); best = min(best, hypot(x - px, y - py)); } n = sqrt(max(0., 1 - best * best)); s += a * n; t += a; x = x * 2.03 + 5; y = y * 2.03 + 9; a *= .5; } return s / t; };
	auto dens = [&](double x, double y) { double r = hypot(x, y); return .98 - r * 1.12 + (bil(x * 2.1 + 20, y * 2.1 + 30) - .72) * 1.25; };
	make("puff", 512, 512, [&](double x, double y) {
		double d = dens(x, y), r = hypot(x, y); double lit = 0; for (int i = 1; i < 5; i++) lit += cl(dens(x - .035 * i, y - .06 * i)) * .34; // how much cloud lies between here and the light
		double l = cl(1.10 - lit * .62 + (d - .5) * .22); return P{ l, l, l, ss(.02, .40, d) * ss(.99, .78, r) }; }, 1);
	// needles: the first instant of a blast, a white ball that is all spikes
	make("needles", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double l = .40 + .52 * pow(noise(a * 170, 3, 170), 2.6) + .16 * noise(a * 34, 8, 34); double thin = pow(noise(a * 340, 5, 340), 3) * .9 * ss(1, .5, r);
		double core = ss(l, l * .55, r); return white(max(core, thin * ss(.98, .4, r) * .8)); });
	// inkburst: the drawn frame of an impact, black strokes that leave the middle free
	make("inkburst", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double k = 0;
		for (int q = 0; q < 2; q++) { double g = q ? 74 : 31; double p = a * g; int i = floor(p); double w = rnd(i, q + 2), from = .30 + .5 * rnd(i, q + 9); double d = fabs(p - i - .5) * 2; double wide = (.25 + .75 * w) * cl((r - from) / (1.15 - from)) * (1 + .5 * (noise(r * 26 + i * 5, i) - .5)); if (rnd(i, q + 30) < (q ? .45 : .8)) k = max(k, ss(wide, wide - .10, d) * (r > from)); }
		for (int i = 0; i < 46; i++) { double b = rnd(i, 71) * 2 * PI, q = .28 + .6 * rnd(i, 72), s = .004 + .014 * pow(rnd(i, 73), 2); k = max(k, ss(s, s - .004, hypot(x - cos(b) * q, y - sin(b) * q))); }
		return P{ .03, .02, .06, k }; });
	// halo: circles of light bent around a hole, thicker at the top
	make("halo", 1024, 1024, [&](double x, double y) {
		double r = hypot(x, y), a = atan2(y, x) / (2 * PI) + .5; double top = .5 + .5 * cos(2 * PI * (a - .25)); double in = .50; double out = in + .10 + .34 * top; if (r < in - .02 || r > .99) return white(0);
		double k = (r - in) / (out - in); double n = 0; for (int q = 0; q < 2; q++) { double g = q ? 46 : 22; double p = r * g; int i = floor(p); n += pow(cl(1 - fabs(p - i - .5) * 2), 1.4) * ss(.3, .8, noise(a * (q ? 8 : 5), i * 3.3 + q * 50, q ? 8 : 5)) * (q ? .5 : .8); }
		return white((1.1 * exp(-pow((r - in - .012) * 60, 2)) + (n * .9 + .22) * cl(1 - k) * ss(-.03, .05, k)) * ss(.99, .9, r)); });
	// aurora: a curtain of light, repeats along v; u is its height
	make("aurora", 256, 1024, [&](double x, double y) {
		double vv = (y + 1) / 2, u = (x + 1) / 2; double foot = .10 + .10 * fbm(vv * 6, 3, 3, 6), ray = .35 + .9 * fbm(vv * 60, 7, 3, 60) * (.5 + fbm(vv * 9, 1, 3, 9)); double hgt = .35 + .6 * noise(vv * 14, 5, 14);
		double k = u - foot; return white(k < 0 ? .9 * exp(k * 40) * ray : ray * exp(-k / hgt * 2.6) * ss(1, .7, u)); });
	return 0;
}
