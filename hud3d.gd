extends CanvasLayer
# Interfaccia del livello 3D: tempo, ansia della mamma, schermata di chiamata
# stile smartphone, avvisi al centro, effetto vignetta da stress, schermate intro/fine.
#
# Foto della mamma (facoltative): metti in res://assets/mamma/ i file
# normale.png, felice.png, arrabbiata.png, scioccata.png, preoccupata.png
# e verranno mostrati nella chiamata al posto dell'iniziale.

const W := 1280.0
const H := 720.0

# stoffa del riquadro intro/fine: trama di lino calda, bordo dorato doppio,
# striscia a quadretti rossi in alto (la tovaglia di casa), angoli arrotondati
const OVERLAY_SHADER := """
shader_type canvas_item;
uniform vec2 size = vec2(720.0, 560.0);
uniform int pat = 0;          // 0 lino, 1 lavagna, 2 velluto damascato, 3 mattoni, 4 carta millimetrata, 5 lava, 6 raggi, 7 pioggia,
                              // 8 tramonto tra le montagne col cavo, 9 nuvole del paradiso, 10 asfalto, 11 videochiamata
uniform vec3 c1 = vec3(0.075, 0.048, 0.04);
uniform vec3 c2 = vec3(0.15, 0.095, 0.068);
uniform vec3 edge_col = vec3(1.0, 0.62, 0.27);
uniform int frame = 0;        // 0 doppio filo, 1 cornice di legno, 2 nastro giallo-nero, 3 neon
uniform int band = 0;         // 1 striscia a quadretti (tovaglia di casa)
uniform vec3 glow = vec3(0.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + 1.0), f.x), f.y);
}
float rbox(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 px = UV * size;
	float d = rbox(px - size * 0.5, size * 0.5, 28.0);
	float a = 1.0 - smoothstep(-1.0, 0.0, d);
	float g = n(px * 0.035) * 0.55 + n(px * 0.17) * 0.3 + h(floor(px)) * 0.15;
	vec3 base = mix(c1, c2, g);
	if (pat == 0) {
		base *= 0.9 + 0.1 * (0.5 + 0.5 * sin(px.x * 1.9) * sin(px.y * 1.9 + sin(px.x * 0.3)));
	} else if (pat == 1) {
		float smear = smoothstep(0.5, 0.95, n(px * vec2(0.011, 0.028) + 3.0));
		base += vec3(0.09, 0.1, 0.09) * smear;
		base += vec3(0.05) * smoothstep(0.75, 1.0, n(px * 0.09 + 7.0));
	} else if (pat == 2) {
		vec2 q = px / 52.0;
		q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
		vec2 cell = fract(q) - 0.5;
		float ang = atan(cell.y, cell.x);
		float r = length(cell * vec2(1.0, 0.75));
		float dam = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.22 - 0.07 * sin(ang * 4.0)));
		dam = max(dam, 1.0 - smoothstep(0.0, 0.05, r - 0.05));
		base = mix(base, base * 1.6 + vec3(0.04, 0.0, 0.01), dam * 0.5);
		base *= 0.85 + 0.3 * n(px * vec2(0.004, 0.02) + TIME * 0.05);
	} else if (pat == 3) {
		vec2 b = px / vec2(58.0, 25.0);
		b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
		vec2 fb = fract(b);
		float mortar = max(1.0 - smoothstep(0.03, 0.05, fb.x), 1.0 - smoothstep(0.07, 0.11, fb.y));
		base = mix(base * (0.75 + 0.5 * h(floor(b))), vec3(0.03, 0.03, 0.035), mortar);
		base += vec3(0.05, 0.06, 0.08) * smoothstep(0.6, 0.9, n(px * 0.02)) ;
	} else if (pat == 4) {
		vec2 gq = abs(fract(px / 24.0) - 0.5);
		vec2 gq2 = abs(fract(px / 120.0) - 0.5);
		base += vec3(0.04, 0.07, 0.12) * step(0.46, max(gq.x, gq.y));
		base += vec3(0.05, 0.09, 0.15) * step(0.493, max(gq2.x, gq2.y));
	} else if (pat == 5) {
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(n(px * 0.022 + vec2(0.0, TIME * 0.04)) - 0.5));
		float crack2 = 1.0 - smoothstep(0.0, 0.025, abs(n(px * 0.05 + 11.0) - 0.5));
		base += vec3(1.0, 0.32, 0.04) * (crack * 0.4 + crack2 * 0.15) * (0.35 + 0.65 * UV.y);
		base += vec3(0.55, 0.12, 0.0) * smoothstep(0.55, 1.0, UV.y) * (0.6 + 0.4 * sin(TIME * 2.0));
	} else if (pat == 6) {
		vec2 o = px - vec2(size.x * 0.5, 10.0);
		float ang = atan(o.y, o.x);
		float ray = step(0.5, fract(ang * 18.0 / 6.2832 + TIME * 0.04));
		base = mix(base, base * 1.45, ray * 0.55 * smoothstep(700.0, 0.0, length(o)));
	} else if (pat == 8) {
		// cielo al tramonto, sole, due catene di montagne e il cavo teso
		base = mix(c1, c2, smoothstep(0.0, 0.75, UV.y)) * (0.92 + 0.08 * g);
		base += vec3(1.0, 0.6, 0.25) * 0.35 * exp(-length((px - vec2(size.x * 0.72, size.y * 0.58)) / vec2(120.0, 90.0)));
		float m1 = size.y * (0.66 - 0.16 * n(vec2(px.x * 0.006, 1.0)) - 0.05 * n(vec2(px.x * 0.03, 4.0)));
		float m2 = size.y * (0.8 - 0.14 * n(vec2(px.x * 0.009, 9.0)) - 0.04 * n(vec2(px.x * 0.05, 2.0)));
		base = mix(base, c1 * 1.4 + vec3(0.12, 0.04, 0.06), step(m1, px.y) * 0.75);
		base = mix(base, c1 * 0.7, step(m2, px.y));
		float wy = size.y * 0.5 + 40.0 * pow((px.x / size.x - 0.5) * 2.0, 2.0) - 40.0;
		base = mix(base, vec3(0.05, 0.04, 0.05), 1.0 - smoothstep(0.6, 1.6, abs(px.y - wy)));
	} else if (pat == 9) {
		float cl = n(px * 0.012 + vec2(TIME * 0.02, 0.0)) * 0.6 + n(px * 0.035 - vec2(TIME * 0.03, 0.0)) * 0.4;
		base = mix(c1, c2, UV.y) + vec3(0.42, 0.38, 0.32) * smoothstep(0.45, 0.8, cl) * (0.4 + 0.6 * UV.y);
		vec2 o = px - vec2(size.x * 0.5, -40.0);
		float ray = step(0.5, fract(atan(o.y, o.x) * 14.0 / 6.2832 + TIME * 0.02));
		base += vec3(0.25, 0.2, 0.08) * ray * smoothstep(650.0, 0.0, length(o)) * 0.5;
	} else if (pat == 10) {
		float grit = h(floor(px * 0.8)) * 0.5 + n(px * 0.08) * 0.5;
		base = mix(c1, c2, grit);
		float dash = step(0.5, fract(px.x / 70.0 - TIME * 0.4)) * (1.0 - smoothstep(3.0, 4.5, abs(px.y - size.y * 0.62)));
		base = mix(base, vec3(0.95, 0.93, 0.86), dash * 0.22);
		base = mix(base, vec3(0.95, 0.85, 0.2), (1.0 - smoothstep(2.0, 3.5, abs(px.y - size.y * 0.9))) * 0.35);
		base *= 0.92 + 0.16 * smoothstep(0.55, 0.9, n(px * 0.01));
	} else if (pat == 11) {
		vec2 tile = vec2(size.x / 4.0, size.y / 4.0);
		vec2 q = px / tile;
		vec2 f = fract(q) * tile;
		float td = rbox(f - tile * 0.5, tile * 0.5 - 6.0, 12.0);
		float idt = h(floor(q));
		vec3 tc = mix(c1 * 0.7, c2 * 1.3, idt) + vec3(0.02, 0.03, 0.05) * n(px * 0.02);
		base = mix(c1 * 0.6, tc, 1.0 - smoothstep(-1.0, 0.0, td));
		float speak = step(0.5, fract(floor(TIME * 0.7 + 0.0) * 0.37 + idt * 2.1)) * step(0.82, idt);
		base = mix(base, vec3(0.3, 0.95, 0.45), (1.0 - smoothstep(0.5, 2.0, abs(td + 2.0))) * speak);
		vec2 hc = f - tile * vec2(0.5, 0.46);
		float head = 1.0 - smoothstep(18.0, 20.0, length(hc));
		float body = 1.0 - smoothstep(34.0, 36.0, length((f - tile * vec2(0.5, 1.05)) * vec2(1.0, 1.3)));
		base = mix(base, base * 1.35 + vec3(0.03), max(head, body) * (1.0 - smoothstep(-1.0, 0.0, td)) * 0.6);
	} else if (pat == 7) {
		float rain = smoothstep(0.9, 1.0, n(vec2(px.x * 0.3, px.y * 0.01 - TIME * 1.6)));
		base += vec3(0.25, 0.04, 0.05) * rain;
		base *= 0.9 + 0.1 * sin(TIME * 3.0 + UV.y * 3.0);
	}
	vec2 c = UV - vec2(0.5, 0.45);
	base *= 1.05 - dot(c, c) * 1.1;
	base += glow * smoothstep(0.65, 0.0, UV.y);
	float vx = step(0.5, fract(px.x / 18.0));
	float vy = step(0.5, fract(px.y / 18.0 + 0.25));
	vec3 vich = mix(vec3(0.97, 0.92, 0.84), vec3(0.74, 0.1, 0.11), (vx + vy) * 0.5);
	float inband = 0.0;
	if (band == 1) {
		inband = max(1.0 - step(18.0, px.y), 1.0 - step(10.0, size.y - px.y));
		base = mix(base, vich, inband);
		base *= 1.0 - 0.4 * smoothstep(30.0, 18.0, px.y) * (1.0 - inband);
	}
	if (frame == 0) {
		base = mix(base, edge_col * (0.85 + 0.15 * g), smoothstep(-4.5, -3.5, d));
		float inner = 1.0 - smoothstep(0.4, 1.4, abs(d + 11.0));
		base = mix(base, edge_col, inner * 0.45 * (1.0 - inband) * step(band == 1 ? 30.0 : 0.0, px.y));
	} else if (frame == 1) {
		float fw = smoothstep(-17.0, -16.0, d);
		float grain = fract(n(px * vec2(0.012, 0.012) + vec2(px.x * 0.002, 0.0)) * 7.0);
		vec3 wood = mix(vec3(0.3, 0.17, 0.08), vec3(0.52, 0.32, 0.16), grain) * (0.85 + 0.15 * h(floor(px * 0.5)));
		base = mix(base, wood, fw);
		base *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 6.0, -d - 17.0)) * (1.0 - fw);
		base = mix(base, vec3(0.75, 0.55, 0.3), (1.0 - smoothstep(0.3, 1.3, abs(d + 3.0))) * 0.6);
	} else if (frame == 2) {
		float fw = smoothstep(-15.0, -14.0, d);
		float stripe = step(0.5, fract((px.x + px.y) / 30.0));
		base = mix(base, mix(vec3(0.06, 0.06, 0.07), vec3(1.0, 0.8, 0.06), stripe), fw);
		base *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 5.0, -d - 15.0)) * (1.0 - fw);
	} else {
		float line = 1.0 - smoothstep(0.5, 1.8, abs(d + 7.0));
		base += edge_col * exp(-abs(d + 7.0) * 0.22) * (0.55 + 0.25 * sin(TIME * 4.0));
		base = mix(base, mix(edge_col, vec3(1.0), 0.45), line);
		base = mix(base, edge_col * 0.6, smoothstep(-2.5, -1.5, d));
	}
	COLOR = vec4(base, a * 0.97);
}
"""

# temi del riquadro: pat, c1, c2, cornice, colore cornice, striscia, bagliore,
# colore titolo, contorno titolo, colore del bottone principale
const TEMI := {
	"cameriere": {"pat": 1, "c1": Color(0.06, 0.13, 0.09), "c2": Color(0.1, 0.19, 0.13), "frame": 1, "edge": Color(0.6, 0.4, 0.2), "band": 0, "glow": Color(0, 0, 0),
		"title": Color(0.98, 0.97, 0.9), "outline": Color(0.02, 0.07, 0.04), "accent": Color(0.92, 0.55, 0.16), "line": Color(0.95, 0.95, 0.88, 0.7)},
	"appuntamento": {"pat": 2, "c1": Color(0.19, 0.02, 0.05), "c2": Color(0.32, 0.05, 0.1), "frame": 0, "edge": Color(1.0, 0.78, 0.4), "band": 0, "glow": Color(0.12, 0.03, 0.05),
		"title": Color(1.0, 0.86, 0.9), "outline": Color(0.28, 0.01, 0.08), "accent": Color(0.88, 0.2, 0.38), "line": Color(1.0, 0.78, 0.4, 0.8)},
	"fuga": {"pat": 3, "c1": Color(0.08, 0.075, 0.08), "c2": Color(0.2, 0.13, 0.11), "frame": 2, "edge": Color(1, 0.8, 0.06), "band": 0, "glow": Color(0.04, 0.06, 0.2),
		"title": Color(1.0, 0.86, 0.1), "outline": Color(0, 0, 0), "accent": Color(0.15, 0.42, 0.95), "line": Color(1, 0.8, 0.06, 0.8)},
	"colloquio": {"pat": 4, "c1": Color(0.04, 0.08, 0.16), "c2": Color(0.07, 0.13, 0.25), "frame": 0, "edge": Color(0.72, 0.8, 0.92), "band": 0, "glow": Color(0.05, 0.08, 0.14),
		"title": Color(1, 1, 1), "outline": Color(0.02, 0.05, 0.16), "accent": Color(0.2, 0.5, 0.95), "line": Color(0.72, 0.8, 0.92, 0.8)},
	"mamma": {"pat": 5, "c1": Color(0.09, 0.025, 0.03), "c2": Color(0.19, 0.045, 0.05), "frame": 0, "edge": Color(1.0, 0.62, 0.27), "band": 1, "glow": Color(0, 0, 0),
		"title": Color(1.0, 0.78, 0.3), "outline": Color(0.25, 0.02, 0.01), "accent": Color(0.86, 0.16, 0.14), "line": Color(1.0, 0.62, 0.27, 0.8)},
	"funambolo": {"pat": 8, "c1": Color(0.2, 0.12, 0.3), "c2": Color(0.85, 0.42, 0.25), "frame": 0, "edge": Color(1.0, 0.75, 0.4), "band": 0, "glow": Color(0, 0, 0),
		"title": Color(1.0, 0.92, 0.75), "outline": Color(0.2, 0.06, 0.12), "accent": Color(0.95, 0.45, 0.2), "line": Color(1.0, 0.8, 0.5, 0.8)},
	"funerale": {"pat": 2, "c1": Color(0.04, 0.03, 0.05), "c2": Color(0.11, 0.07, 0.13), "frame": 0, "edge": Color(0.78, 0.66, 0.4), "band": 0, "glow": Color(0.06, 0.04, 0.02),
		"title": Color(0.95, 0.93, 0.88), "outline": Color(0.0, 0.0, 0.0), "accent": Color(0.45, 0.3, 0.55), "line": Color(0.78, 0.66, 0.4, 0.8)},
	"call": {"pat": 11, "c1": Color(0.07, 0.09, 0.13), "c2": Color(0.14, 0.18, 0.25), "frame": 3, "edge": Color(0.35, 0.6, 1.0), "band": 0, "glow": Color(0.0, 0.04, 0.1),
		"title": Color(1, 1, 1), "outline": Color(0.05, 0.1, 0.3), "accent": Color(0.3, 0.45, 0.95), "line": Color(0.5, 0.7, 1.0, 0.8)},
	"patente": {"pat": 10, "c1": Color(0.09, 0.09, 0.1), "c2": Color(0.2, 0.2, 0.21), "frame": 2, "edge": Color(1, 0.8, 0.06), "band": 0, "glow": Color(0.02, 0.05, 0.12),
		"title": Color(0.98, 0.98, 0.95), "outline": Color(0.55, 0.04, 0.04), "accent": Color(0.85, 0.15, 0.15), "line": Color(1, 0.85, 0.2, 0.8)},
	"aldila": {"pat": 9, "c1": Color(0.24, 0.25, 0.45), "c2": Color(0.42, 0.36, 0.52), "frame": 0, "edge": Color(1.0, 0.85, 0.45), "band": 0, "glow": Color(0.15, 0.12, 0.05),
		"title": Color(1.0, 0.93, 0.62), "outline": Color(0.3, 0.2, 0.05), "accent": Color(0.85, 0.65, 0.2), "line": Color(1.0, 0.9, 0.55, 0.85)},
	"dentista": {"pat": 4, "c1": Color(0.03, 0.12, 0.13), "c2": Color(0.06, 0.22, 0.24), "frame": 0, "edge": Color(0.6, 0.95, 0.95), "band": 0, "glow": Color(0.02, 0.1, 0.1),
		"title": Color(0.92, 1.0, 1.0), "outline": Color(0.0, 0.18, 0.2), "accent": Color(0.2, 0.75, 0.75), "line": Color(0.6, 0.95, 0.95, 0.85)},
	"inferno": {"pat": 3, "c1": Color(0.12, 0.02, 0.0), "c2": Color(0.3, 0.05, 0.01), "frame": 2, "edge": Color(1.0, 0.5, 0.1), "band": 1, "glow": Color(0.2, 0.04, 0.0),
		"title": Color(1.0, 0.75, 0.25), "outline": Color(0.2, 0.0, 0.0), "accent": Color(0.95, 0.3, 0.05), "line": Color(1.0, 0.5, 0.15, 0.85)},
	"purgatorio": {"pat": 9, "c1": Color(0.1, 0.12, 0.16), "c2": Color(0.3, 0.3, 0.34), "frame": 0, "edge": Color(0.85, 0.9, 1.0), "band": 0, "glow": Color(0.06, 0.08, 0.1),
		"title": Color(0.95, 0.97, 1.0), "outline": Color(0.08, 0.1, 0.2), "accent": Color(0.55, 0.7, 0.9), "line": Color(0.85, 0.9, 1.0, 0.85)},
	"paradiso": {"pat": 9, "c1": Color(0.35, 0.3, 0.12), "c2": Color(0.7, 0.6, 0.3), "frame": 3, "edge": Color(1.0, 0.95, 0.7), "band": 0, "glow": Color(0.2, 0.17, 0.05),
		"title": Color(1.0, 1.0, 0.92), "outline": Color(0.4, 0.28, 0.02), "accent": Color(1.0, 0.82, 0.3), "line": Color(1.0, 0.95, 0.65, 0.9)},
	"eredita": {"pat": 5, "c1": Color(0.08, 0.03, 0.1), "c2": Color(0.18, 0.06, 0.2), "frame": 0, "edge": Color(0.85, 0.6, 1.0), "band": 1, "glow": Color(0.05, 0.0, 0.08),
		"title": Color(0.95, 0.8, 1.0), "outline": Color(0.2, 0.02, 0.25), "accent": Color(0.6, 0.25, 0.85), "line": Color(0.85, 0.6, 1.0, 0.8)},
	"win": {"pat": 6, "c1": Color(0.02, 0.2, 0.08), "c2": Color(0.06, 0.36, 0.14), "frame": 3, "edge": Color(1.0, 0.85, 0.3), "band": 0, "glow": Color(0.08, 0.12, 0.02),
		"title": Color(1, 1, 1), "outline": Color(0.0, 0.2, 0.06), "accent": Color(0.18, 0.72, 0.3), "line": Color(1.0, 0.85, 0.3, 0.85)},
	"lose": {"pat": 7, "c1": Color(0.2, 0.015, 0.025), "c2": Color(0.36, 0.035, 0.045), "frame": 3, "edge": Color(1.0, 0.25, 0.2), "band": 0, "glow": Color(0.1, 0.0, 0.0),
		"title": Color(1, 1, 1), "outline": Color(0.32, 0.0, 0.02), "accent": Color(0.88, 0.18, 0.16), "line": Color(1.0, 0.4, 0.35, 0.85)},
}

const MOOD_COLORS := {
	"normale": Color(0.36, 0.55, 0.95),
	"felice": Color(0.3, 0.82, 0.45),
	"arrabbiata": Color(0.95, 0.25, 0.22),
	"scioccata": Color(0.98, 0.62, 0.15),
	"preoccupata": Color(0.85, 0.7, 0.25),
}

const KEYS := ["I", "O", "P"]   # tasti per rispondere
# livelli dove 1 / 2 / 3 rispondono all'ALTRA persona (selezionatrice, capo): li' la mamma si risponde solo con I / O / P
const SENZA_NUMERI := ["colloquio3d", "call3d"]

var level_title := "LIVELLO 1  ·  IL CAMERIERE"   # da impostare prima di add_child
var notice_y := 300.0                             # altezza degli avvisi al centro (prima di add_child)
var ansia_title := "ANSIA DELLA MAMMA"            # livello 5: "RABBIA DELLA MAMMA" (prima di add_child)
var status_text := ""                             # se non vuoto sostituisce "In chiamata · 00:00"
var talking := false
var voice := false              # true mentre si sente la voce della mamma (anima le onde)
var peek := true                # false: le risposte non si leggono (livello 2: non stai guardando il telefono)
var cur_answers: Array = []
var subtitle_t := 0.0
var splash_t := -1.0
var call_time := 0.0
var notice_t := 0.0
var reaction_t := 0.0

var vignette: ColorRect
var time_bar: ProgressBar
var time_label: Label
var ansia_bar: ProgressBar
var ansia_fill: StyleBoxFlat
var card: Panel
var avatar: Panel
var avatar_style: StyleBoxFlat
var avatar_letter: Label
var avatar_photo: TextureRect
var status_label: Label
var wave: Array[ColorRect] = []
var question: Label
var answer_panels: Array[Panel] = []
var answer_styles: Array[StyleBoxFlat] = []
var answer_labels: Array[Label] = []
var answer_bar: ProgressBar
var reaction: Label
var notice_label: Label
var meter_panel: Panel
var meter_label: Label
var meter_bar: ProgressBar
var meter_fill: StyleBoxFlat
var meter_col := Color(0.95, 0.35, 0.55)
var hint_label: Label
# livello 4: seconda barra (sudore) e seconda conversazione (la selezionatrice, tasti 1/2/3)
var meter2_panel: Panel
var meter2_label: Label
var meter2_bar: ProgressBar
var meter2_fill: StyleBoxFlat
var card2: Panel
var card2_name: Label
var card2_badge: Label
var card2_badge_style: StyleBox
var card2_sub: Label
var question2: Label
var answer2_panels: Array[Panel] = []
var answer2_styles: Array[StyleBoxFlat] = []
var answer2_labels: Array[Label] = []
var answer2_bar: ProgressBar
var sweat_v := 0.0
var shader_t := 0.0
var subtitle: Label
var splash_rect: ColorRect
var overlay: ColorRect
var overlay_title: Label
var overlay_body: Label
var overlay_buttons: HBoxContainer
var overlay_mat: ShaderMaterial
var overlay_deco: Control
var overlay_lines: Array = []
var overlay_mood := "intro"
var overlay_accent := Color(0.93, 0.45, 0.14)
var overlay_t := 0.0
const Riquadro := preload("res://riquadro.gd")
var font_bold: Font = load("res://assets/font/Poppins-Bold.ttf")
var font_med: Font = load("res://assets/font/Poppins-Medium.ttf")
var photos := {}
# controller: tastini da cambiare quando si passa da tastiera a joypad
var errori := 0                 # risposte sbagliate alla mamma in questa partita (obiettivi)
var key_caps: Array = []        # [Panel, Label, testo tastiera, tasto pad, colore tastiera]
var overlay_caps: Array = []    # [Label, IconaPad]
var pad_legend: Control
# intro con la storia in una vignetta e i comandi disegnati come tasti (comandi.gd)
const Comandi := preload("res://comandi.gd")
var overlay_box: Control
var overlay_cloth: ColorRect
var overlay_drop: Panel
var storia_panel: Panel
var storia_label: Label
var tab_storia: Label
var tab_comandi: Label
var comandi_grid: Control
# scenetta a fumetto dopo INIZIA (scenette.gd)
const Scenette := preload("res://scenette.gd")
var scenetta: Control
var _lascia_invio := false
var _mouse_auto := false           # il puntatore l'ha mostrato l'HUD (mouse mosso in un livello col mouse nascosto)
var _mouse_fermo := 0.0
const PAD_RISPOSTE := ["X", "Y", "B"]
const PAD_RISPOSTE2 := ["←", "↑", "→"]


func _ready() -> void:
	layer = 5
	for m in MOOD_COLORS:
		var p := "res://assets/mamma/%s.png" % m
		if ResourceLoader.exists(p):
			photos[m] = load(p)
		elif FileAccess.file_exists(p):
			var img := Image.load_from_file(p)
			if img != null and not img.is_empty():
				photos[m] = ImageTexture.create_from_image(img)
	_build()
	add_to_group("hud3d")
	Pad.device_changed.connect(_on_pad_changed)
	_refresh_pad()


# ------------------------------------------------------------ costruzione

func _style(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s


func _label(parent: Node, txt: String, pos: Vector2, size: Vector2, fs: int, col: Color = Color.WHITE, outline: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(parent: Node, pos: Vector2, size: Vector2, style: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


# etichetta a "linguetta" (LA SITUAZIONE / COMANDI) sopra la vignetta e i tasti
func _tab(parent: Node, txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.14, 0.07, 0.03))
	var st := _style(Color(1, 0.75, 0.3), 9, Color(0.13, 0.07, 0.04), 2)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", st)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _bar(parent: Node, pos: Vector2, size: Vector2, fill: StyleBoxFlat) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = size
	b.min_value = 0
	b.max_value = 100
	b.show_percentage = false
	b.add_theme_stylebox_override("background", _style(Color(1, 1, 1, 0.12), 4))
	b.add_theme_stylebox_override("fill", fill)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(b)
	return b


func _build() -> void:
	# vignetta e aberrazione cromatica che aumentano con lo stress
	vignette = ColorRect.new()
	vignette.size = Vector2(W, H)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float stress = 0.0;
uniform float sweat = 0.0;     // livello 4: gocce di sudore che colano sugli occhi (0..1)
uniform float time = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	// gocce: due strati di celle, ogni goccia scivola giu' a velocita' diversa e deforma l'immagine
	vec2 drop = vec2(0.0);
	float mask = 0.0;
	if (sweat > 0.01) {
		for (int layer = 0; layer < 2; layer++) {
			float sc = layer == 0 ? 6.0 : 11.0;
			vec2 g = uv * vec2(16.0 / 9.0, 1.0) * sc;
			vec2 cell = floor(g);
			float pres = h1(cell + float(layer) * 7.31);
			// piu' sudore = piu' gocce; si concentrano in alto (la fronte) e ai lati
			float bias = 1.0 - uv.y * 0.6;
			if (pres < sweat * 0.75 * bias) {
				float sp = 0.04 + 0.08 * h1(cell + 3.1);
				vec2 cpos = vec2(0.25 + 0.5 * h1(cell + 1.7), fract(0.15 + 0.7 * h1(cell + 2.9) + time * sp));
				vec2 dd = fract(g) - cpos;
				dd.y *= 0.75;
				float rad = (layer == 0 ? 0.2 : 0.14) * (0.55 + 0.45 * h1(cell + 5.0));
				float m = smoothstep(rad, rad * 0.55, length(dd));
				// scia bagnata sopra la goccia
				float trail = smoothstep(0.05, 0.0, abs(dd.x)) * smoothstep(0.0, -0.35, dd.y) * 0.35;
				drop += dd * m * 0.07 / sc * 6.0;
				mask = max(mask, max(m, trail));
			}
		}
	}
	vec2 suv = uv - drop;
	float blur = smoothstep(0.55, 1.0, sweat) * 1.6 + mask * 1.2;
	vec2 c = uv - 0.5;
	float d = dot(c, c);
	vec2 off = c * d * (0.006 + stress * 0.03);
	vec3 col;
	col.r = textureLod(screen_tex, suv + off, blur).r;
	col.g = textureLod(screen_tex, suv, blur).g;
	col.b = textureLod(screen_tex, suv - off, blur).b;
	col += vec3(0.06) * mask * sweat;
	float vig = smoothstep(0.12, 0.6, d * (1.4 + stress * 1.2));
	vec3 tint = mix(vec3(0.0), vec3(0.35, 0.0, 0.0), stress);
	col = mix(col, tint, vig * (0.55 + 0.35 * stress));
	COLOR = vec4(col, 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	vignette.material = sm
	add_child(vignette)

	# tempo (in alto a sinistra)
	var tl := _panel(self, Vector2(24, 22), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	_label(tl, level_title, Vector2(18, 10), Vector2(250, 24), 15, Color(1, 1, 1, 0.75))
	time_label = _label(tl, "60", Vector2(270, 8), Vector2(52, 30), 22, Color.WHITE)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_bar = _bar(tl, Vector2(18, 46), Vector2(304, 8), _style(Color(1, 1, 1, 0.85), 4))

	# ansia (in alto a destra)
	var ar := _panel(self, Vector2(W - 364, 22), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	_label(ar, ansia_title, Vector2(18, 10), Vector2(300, 24), 15, Color(1, 0.75, 0.75, 0.9))
	ansia_fill = _style(Color(0.3, 0.8, 0.4), 4)
	ansia_bar = _bar(ar, Vector2(18, 46), Vector2(304, 8), ansia_fill)

	# chiamata (a destra)
	card = _panel(self, Vector2(W - 404, 128), Vector2(380, 470), _style(Color(0.05, 0.06, 0.08, 0.78), 24, Color(1, 1, 1, 0.08), 1))
	# foto profilo quadrata (stile WhatsApp) con bordo colorato secondo l'umore
	avatar_style = _style(MOOD_COLORS["normale"], 26)
	avatar = _panel(card, Vector2(20, 20), Vector2(104, 104), avatar_style)
	avatar_letter = _label(avatar, "M", Vector2(0, 24), Vector2(104, 56), 40, Color.WHITE)
	avatar_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_photo = TextureRect.new()
	avatar_photo.position = Vector2(4, 4)
	avatar_photo.size = Vector2(96, 96)
	avatar_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_child(avatar_photo)
	_label(card, "Mamma ", Vector2(140, 20), Vector2(230, 34), 26, Color.WHITE)
	status_label = _label(card, "In chiamata · 00:00", Vector2(140, 52), Vector2(230, 24), 15, Color(1, 1, 1, 0.55))
	for i in 16:
		var b := ColorRect.new()
		b.color = Color(0.45, 0.95, 0.6, 0.75)
		b.position = Vector2(140 + i * 14, 102)
		b.size = Vector2(6, 4)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(b)
		wave.append(b)
	question = _label(card, "", Vector2(20, 142), Vector2(340, 98), 22, Color.WHITE)
	for i in 3:
		var st := _style(Color(1, 1, 1, 0.07), 14)
		var p := _panel(card, Vector2(20, 246 + i * 62), Vector2(340, 54), st)
		var key := _panel(p, Vector2(10, 9), Vector2(36, 36), _style(Color(1, 1, 1, 0.15), 10))
		# sul tastino: "1 I" = si risponde col numero o con la lettera (dove i numeri non servono ad altro)
		var kt: String = KEYS[i] if _level_scene() in SENZA_NUMERI else "%d %s" % [i + 1, KEYS[i]]
		var kl := _label(key, kt, Vector2(0, 6), Vector2(36, 28), 18 if kt.length() == 1 else 14, Color.WHITE)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_caps.append([key, kl, kt, PAD_RISPOSTE[i], Color(1, 1, 1, 0.15)])
		_cliccabile(p, [KEY_I, KEY_O, KEY_P][i], true)
		var al := _label(p, "", Vector2(56, 6), Vector2(276, 44), 16, Color(1, 1, 1, 0.92))
		al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		answer_panels.append(p)
		answer_styles.append(st)
		answer_labels.append(al)
	answer_bar = _bar(card, Vector2(20, 440), Vector2(340, 6), _style(Color(1, 0.82, 0.4), 3))
	hint_label = _label(card, "", Vector2(20, 250), Vector2(340, 170), 20, Color(1, 0.9, 0.75), true)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# barra in piu' (livello 2: interesse di lei), sotto il tempo; nascosta finche' non serve
	meter_panel = _panel(self, Vector2(24, 108), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	meter_label = _label(meter_panel, "", Vector2(18, 10), Vector2(300, 24), 15, Color(1, 0.8, 0.88, 0.95))
	meter_fill = _style(meter_col, 4)
	meter_bar = _bar(meter_panel, Vector2(18, 46), Vector2(304, 8), meter_fill)
	meter_panel.visible = false
	meter2_panel = _panel(self, Vector2(24, 194), Vector2(340, 74), _style(Color(0.04, 0.05, 0.07, 0.6), 16))
	meter2_label = _label(meter2_panel, "", Vector2(18, 10), Vector2(300, 24), 15, Color(0.75, 0.9, 1.0, 0.95))
	meter2_fill = _style(Color(0.45, 0.75, 1.0), 4)
	meter2_bar = _bar(meter2_panel, Vector2(18, 46), Vector2(304, 8), meter2_fill)
	meter2_panel.visible = false
	# scheda delle domande della selezionatrice (a sinistra, simmetrica alla chiamata della mamma)
	card2 = _panel(self, Vector2(24, 282), Vector2(380, 306), _style(Color(0.06, 0.06, 0.08, 0.8), 22, Color(1, 1, 1, 0.08), 1))
	var badge := _panel(card2, Vector2(18, 16), Vector2(44, 44), _style(Color(0.2, 0.26, 0.45), 22))
	card2_badge = _label(badge, "RF", Vector2(0, 9), Vector2(44, 26), 17, Color.WHITE)
	card2_badge_style = badge.get_theme_stylebox("panel")
	card2_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card2_name = _label(card2, "Dott.ssa Ferraris", Vector2(74, 14), Vector2(290, 26), 19, Color.WHITE)
	card2_sub = _label(card2, "ti sta facendo una domanda", Vector2(74, 38), Vector2(290, 20), 13, Color(1, 1, 1, 0.5))
	question2 = _label(card2, "", Vector2(18, 68), Vector2(346, 56), 18, Color.WHITE)
	for i in 3:
		var st := _style(Color(1, 1, 1, 0.07), 12)
		var p := _panel(card2, Vector2(18, 128 + i * 52), Vector2(346, 46), st)
		var key := _panel(p, Vector2(8, 7), Vector2(32, 32), _style(Color(0.45, 0.6, 1.0, 0.3), 9))
		var kl := _label(key, str(i + 1), Vector2(0, 3), Vector2(32, 26), 17, Color.WHITE)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_caps.append([key, kl, str(i + 1), PAD_RISPOSTE2[i], Color(0.45, 0.6, 1.0, 0.3)])
		_cliccabile(p, [KEY_1, KEY_2, KEY_3][i], false)
		var al := _label(p, "", Vector2(48, 3), Vector2(292, 40), 15, Color(1, 1, 1, 0.92))
		al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		answer2_panels.append(p)
		answer2_styles.append(st)
		answer2_labels.append(al)
	answer2_bar = _bar(card2, Vector2(18, 288), Vector2(346, 6), _style(Color(0.55, 0.7, 1.0), 3))
	card2.visible = false

	# battute dei personaggi in basso al centro
	subtitle = _label(self, "", Vector2(60, 600), Vector2(780, 90), 24, Color.WHITE, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	# schizzo (vino in faccia): rosso che cola
	splash_rect = ColorRect.new()
	splash_rect.size = Vector2(W, H)
	splash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssh := Shader.new()
	ssh.code = """
shader_type canvas_item;
uniform float amount = 0.0;
uniform float drip = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float col_id = floor(uv.x * 36.0);
	float dl = 0.25 + 0.75 * h(col_id);
	float wob = 0.5 + 0.5 * sin(uv.x * 140.0 + h(col_id) * 6.0);
	float edge = 0.15 + drip * dl + wob * 0.04;
	float wet = smoothstep(edge + 0.02, edge - 0.02, uv.y);
	float blob = smoothstep(0.75, 0.15, length((uv - vec2(0.5, 0.35)) * vec2(1.4, 1.0)));
	float a = clamp(max(wet, blob), 0.0, 1.0) * amount;
	vec3 c = mix(vec3(0.35, 0.01, 0.05), vec3(0.6, 0.04, 0.09), h(col_id + 3.0) * 0.6 + uv.y * 0.3);
	COLOR = vec4(c, a * 0.93);
}
"""
	var ssm := ShaderMaterial.new()
	ssm.shader = ssh
	splash_rect.material = ssm
	splash_rect.visible = false
	add_child(splash_rect)
	reaction = _label(self, "", Vector2(W - 404, 608), Vector2(380, 80), 20, Color.WHITE, true)
	reaction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	notice_label = _label(self, "", Vector2(200, notice_y), Vector2(660, 60), 36, Color(1, 0.85, 0.6), true)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# schermata intro / fine: riquadro "di stoffa" (trama calda, bordo dorato, striscia a quadretti
	# come la tovaglia di casa), titolo con contorno deciso e due bottoni (tastiera o mouse)
	overlay = ColorRect.new()
	overlay.size = Vector2(W, H)
	overlay.color = Color(0.02, 0.015, 0.01, 0.66)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	var bw := 720.0
	var bh := 560.0
	var box := Control.new()
	box.position = Vector2(W * 0.5 - bw * 0.5, H * 0.5 - bh * 0.5)
	box.size = Vector2(bw, bh)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(box)
	# ombra morbida sotto il riquadro
	overlay_box = box
	var drop := _panel(box, Vector2(-6, 10), Vector2(bw + 12, bh + 12), _style(Color(0, 0, 0, 0.0), 34))
	overlay_drop = drop
	(drop.get_theme_stylebox("panel") as StyleBoxFlat).shadow_color = Color(0, 0, 0, 0.55)
	(drop.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 26
	var cloth := ColorRect.new()
	cloth.size = Vector2(bw, bh)
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csh := Shader.new()
	csh.code = OVERLAY_SHADER
	var cmat := ShaderMaterial.new()
	cmat.shader = csh
	cmat.set_shader_parameter("size", Vector2(bw, bh))
	cloth.material = cmat
	overlay_mat = cmat
	overlay_cloth = cloth
	box.add_child(cloth)
	overlay_title = _label(box, "", Vector2(20, 34), Vector2(bw - 40, 70), 46, Color(1, 0.82, 0.45))
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_title.add_theme_font_override("font", font_bold)
	overlay_title.add_theme_color_override("font_outline_color", Color(0.16, 0.05, 0.02, 1.0))
	overlay_title.add_theme_constant_override("outline_size", 16)
	overlay_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	overlay_title.add_theme_constant_override("shadow_offset_x", 0)
	overlay_title.add_theme_constant_override("shadow_offset_y", 5)
	overlay_title.add_theme_constant_override("shadow_outline_size", 16)
	# filetto sotto il titolo con il rombo al centro
	for side in [-1, 1]:
		var line := ColorRect.new()
		line.color = Color(1.0, 0.6, 0.26, 0.75)
		line.size = Vector2(150, 2)
		line.position = Vector2(bw * 0.5 + (16 if side > 0 else -166), 114)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(line)
		overlay_lines.append(line)
	var gem := ColorRect.new()
	gem.color = Color(1.0, 0.6, 0.26)
	gem.size = Vector2(10, 10)
	gem.pivot_offset = Vector2(5, 5)
	gem.rotation = PI * 0.25
	gem.position = Vector2(bw * 0.5 - 5, 110)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gem)
	overlay_lines.append(gem)
	overlay_body = _label(box, "", Vector2(36, 128), Vector2(bw - 72, 318), 20, Color(1, 0.96, 0.9, 0.93))
	overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_body.add_theme_font_override("font", font_med)
	overlay_body.add_theme_constant_override("line_spacing", 2)
	# vignetta della storia: foglio color crema con bordo scuro da fumetto
	var sst := _style(Color(1.0, 0.965, 0.89, 0.97), 16, Color(0.13, 0.07, 0.04), 3)
	sst.shadow_color = Color(0, 0, 0, 0.45)
	sst.shadow_size = 0
	sst.shadow_offset = Vector2(4, 5)
	storia_panel = _panel(box, Vector2(34, 140), Vector2(bw - 68, 100), sst)
	storia_label = _label(storia_panel, "", Vector2(22, 14), Vector2(bw - 68 - 44, 80), 18, Color(0.17, 0.1, 0.06))
	storia_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	storia_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storia_label.add_theme_font_override("font", font_med)
	storia_label.add_theme_constant_override("line_spacing", 3)
	storia_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tab_storia = _tab(box, "LA SITUAZIONE")
	tab_comandi = _tab(box, "COMANDI")
	for n in [storia_panel, tab_storia, tab_comandi]:
		n.visible = false
	overlay_buttons = HBoxContainer.new()
	overlay_buttons.position = Vector2(30, bh - 96)
	overlay_buttons.size = Vector2(bw - 60, 62)
	overlay_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay_buttons.add_theme_constant_override("separation", 26)
	box.add_child(overlay_buttons)
	# adesivi, coppa, faccina che piange... sopra il riquadro (ma senza bloccare i clic)
	overlay_deco = Riquadro.new()
	overlay_deco.font_b = font_bold
	overlay_deco.font_m = font_med
	overlay.add_child(overlay_deco)
	scenetta = Scenette.new()
	scenetta.font_b = font_bold
	scenetta.font_m = font_med
	scenetta.photos = photos
	add_child(scenetta)
	clear_question()
	set_mood("normale")


# ------------------------------------------------------------ API usata dal livello

func set_time(left: float, total: float) -> void:
	time_label.text = str(int(ceil(maxf(left, 0.0))))
	time_bar.value = clampf(left / total, 0.0, 1.0) * 100.0


func set_ansia(v: float) -> void:
	ansia_bar.value = clampf(v, 0.0, 100.0)
	ansia_fill.bg_color = Color(0.3, 0.8, 0.4).lerp(Color(0.95, 0.2, 0.2), clampf(v / 100.0, 0.0, 1.0))


func set_stress(v: float) -> void:
	(vignette.material as ShaderMaterial).set_shader_parameter("stress", clampf(v, 0.0, 1.0))


func set_mood(m: String) -> void:
	avatar_style.bg_color = MOOD_COLORS.get(m, MOOD_COLORS["normale"])
	if photos.has(m):
		avatar_photo.texture = photos[m]
	elif photos.has("normale"):
		avatar_photo.texture = photos["normale"]
	else:
		avatar_photo.texture = null
	avatar_letter.visible = avatar_photo.texture == null


func show_question(q: String, answers: Array) -> void:
	question.text = "“" + q + "”"
	cur_answers = answers.duplicate()
	for i in 3:
		answer_styles[i].bg_color = Color(1, 1, 1, 0.07)
		answer_panels[i].modulate = Color(1, 1, 1, 1)
	_refresh_answers()
	talking = true


func clear_question() -> void:
	question.text = "…"
	cur_answers = []
	# tra una domanda e l'altra le righe delle risposte spariscono (righe vuote con i tasti sembravano una domanda senza testo)
	for i in 3:
		answer_panels[i].modulate = Color(1, 1, 1, 0.0)
	_refresh_answers()
	answer_bar.value = 0
	talking = false


# Livello 2: le risposte si leggono solo guardando il telefono (peek = true).
func set_peek(open: bool) -> void:
	if open == peek:
		return
	peek = open
	_refresh_answers()


func _refresh_answers() -> void:
	var has := cur_answers.size() == 3
	for i in 3:
		if not has:
			answer_labels[i].text = ""
		elif peek:
			answer_labels[i].text = str(cur_answers[i])
		else:
			answer_labels[i].text = ""
		answer_labels[i].visible = peek or not has
	hint_label.text = "" if peek or not has else ("Le risposte sono sul telefono...\n\nTieni premuto  A\nper abbassare lo sguardo" if Pad.in_uso else "Le risposte sono sul telefono...\n\nTieni premuto  SPAZIO\nper abbassare lo sguardo")
	card.modulate = Color(1, 1, 1, 1.0 if peek else 0.8)


func show_meter(title: String, col: Color) -> void:
	meter_label.text = title
	meter_col = col
	meter_panel.visible = true


func set_meter(v: float) -> void:
	meter_bar.value = clampf(v, 0.0, 100.0)
	var low := clampf((40.0 - v) / 40.0, 0.0, 1.0)
	meter_fill.bg_color = meter_col.lerp(Color(0.55, 0.55, 0.6), low * 0.6)


func show_meter2(title: String, col: Color) -> void:
	meter2_label.text = title
	meter2_fill.bg_color = col
	meter2_panel.visible = true


# v: 0..100. La barra del sudore diventa rossa quando e' quasi piena.
func set_meter2(v: float) -> void:
	meter2_bar.value = clampf(v, 0.0, 100.0)
	meter2_fill.bg_color = Color(0.45, 0.75, 1.0).lerp(Color(1.0, 0.3, 0.25), clampf((v - 55.0) / 40.0, 0.0, 1.0))


func set_sweat(v: float) -> void:
	sweat_v = clampf(v, 0.0, 1.0)


func show_card2(on: bool) -> void:
	card2.visible = on


func show_question2(q: String, answers: Array) -> void:
	question2.text = "“" + q + "”"
	for i in 3:
		answer2_styles[i].bg_color = Color(1, 1, 1, 0.07)
		answer2_labels[i].text = str(answers[i])
		answer2_panels[i].modulate = Color(1, 1, 1, 1)
	card2.modulate = Color(1, 1, 1, 1)


func clear_question2() -> void:
	question2.text = "…"
	for i in 3:
		answer2_labels[i].text = ""
		answer2_panels[i].modulate = Color(1, 1, 1, 0.35)
	answer2_bar.value = 0
	card2.modulate = Color(1, 1, 1, 0.75)


func set_answer_timer2(frac: float) -> void:
	answer2_bar.value = clampf(frac, 0.0, 1.0) * 100.0


func mark_answer2(slot: int, good: bool) -> void:
	if slot >= 0 and slot < 3:
		answer2_styles[slot].bg_color = Color(0.25, 0.75, 0.4, 0.55) if good else Color(0.9, 0.25, 0.25, 0.55)


func say(who: String, txt: String, col: Color = Color(1, 0.82, 0.9)) -> void:
	subtitle.text = who + ":  «" + txt + "»" if who != "" else txt
	subtitle.add_theme_color_override("font_color", col)
	subtitle_t = 2.8


func splash() -> void:
	Pad.vibra(0.5, 0.7, 0.45)
	splash_t = 0.0
	splash_rect.visible = true


func set_answer_timer(frac: float) -> void:
	answer_bar.value = clampf(frac, 0.0, 1.0) * 100.0


func mark_answer(slot: int, good: bool) -> void:
	Obiettivi.risposta(good)
	if not good:
		errori += 1
	if slot >= 0 and slot < 3:
		answer_styles[slot].bg_color = Color(0.25, 0.75, 0.4, 0.55) if good else Color(0.9, 0.25, 0.25, 0.55)


func react(txt: String, good: bool) -> void:
	reaction.text = txt
	reaction.add_theme_color_override("font_color", Color(0.6, 1.0, 0.65) if good else Color(1.0, 0.55, 0.5))
	reaction_t = 2.5
	if not good:
		Pad.vibra(0.25, 0.5, 0.18)


func notice(txt: String) -> void:
	notice_label.text = txt
	notice_t = 1.1


# buttons: [[testo, tasto, principale], ...]. Il bottone "preme" il tasto (INVIO, ESC, R...):
# il livello lo riceve come se l'avessi premuto sulla tastiera.
# mood: "intro" (tema del livello), "win" (verde, coppa) o "lose" (rosso, faccina che piange)
func show_overlay(title: String, body: String, buttons: Array = [], mood: String = "intro") -> void:
	overlay_title.text = title
	overlay_body.text = body
	overlay_mood = mood
	overlay_t = 0.0
	var lv := _level_theme()
	var th: Dictionary = TEMI[mood if mood != "intro" else lv]
	for k in ["pat", "frame", "band"]:
		overlay_mat.set_shader_parameter(k, int(th[k]))
	overlay_mat.set_shader_parameter("c1", th["c1"])
	overlay_mat.set_shader_parameter("c2", th["c2"])
	overlay_mat.set_shader_parameter("edge_col", th["edge"])
	overlay_mat.set_shader_parameter("glow", th["glow"])
	overlay_title.add_theme_color_override("font_color", th["title"])
	overlay_title.add_theme_color_override("font_outline_color", th["outline"])
	overlay_accent = th["accent"]
	for l in overlay_lines:
		(l as ColorRect).color = th["line"]
	# vittoria / sconfitta: coppa o faccina sopra, quindi titolo e testo piu' in basso
	var top := 0.0 if mood == "intro" else 74.0
	overlay_title.position.y = 34 + top
	overlay_title.pivot_offset = overlay_title.size * 0.5
	overlay_title.scale = Vector2.ONE
	overlay_title.rotation = 0.0
	for l in overlay_lines:
		(l as Control).position.y = (110.0 if l is ColorRect and (l as ColorRect).rotation != 0.0 else 114.0) + top
	overlay_body.position.y = 128 + top
	overlay_body.size.y = 318 - top
	_layout_intro(body if mood == "intro" else "", 0.0)
	overlay_deco.setup(lv, mood)
	for c in overlay_buttons.get_children():
		c.queue_free()
	overlay_caps.clear()
	if pad_legend != null:
		pad_legend.queue_free()
		pad_legend = null
	if mood == "intro" and Pad.connesso() and not comandi_grid_attivo():
		pad_legend = Pad.legenda(_level_scene(), font_med)
		if pad_legend != null:
			var bg := PanelContainer.new()
			var st := _style(Color(0.03, 0.03, 0.05, 0.82), 16, Color(1, 1, 1, 0.12), 1)
			st.content_margin_left = 16
			st.content_margin_right = 16
			st.content_margin_top = 5
			st.content_margin_bottom = 5
			bg.add_theme_stylebox_override("panel", st)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bg.add_child(pad_legend)
			overlay.add_child(bg)
			bg.reset_size()
			bg.position = Vector2(W * 0.5 - bg.size.x * 0.5, 650)
			pad_legend = bg
	if mood == "lose":
		Pad.vibra(0.6, 1.0, 0.6)
		Obiettivi.fine_livello(_level_scene(), false, errori, ansia_bar.value)
	elif mood == "win":
		Pad.vibra(0.35, 0.0, 0.3)
		Obiettivi.fine_livello(_level_scene(), true, errori, ansia_bar.value)
	for b in buttons:
		overlay_buttons.add_child(_overlay_button(str(b[0]), int(b[1]), bool(b[2]) if b.size() > 2 else false))
	if comandi_grid_attivo() and Pad.connesso():
		# col controller: la legenda dei tasti del pad al posto della griglia (si scambiano in _refresh_pad)
		var leg := Pad.legenda(_level_scene(), font_med)
		if leg != null:
			overlay_box.add_child(leg)
			leg.reset_size()
			var sc := minf(1.0, (overlay_box.size.x - 40.0) / maxf(1.0, leg.size.x))
			leg.scale = Vector2(sc, sc)
			leg.position = Vector2(overlay_box.size.x * 0.5 - leg.size.x * sc * 0.5, comandi_grid.position.y + comandi_grid.size.y * 0.5 - leg.size.y * sc * 0.5)
			pad_legend = leg
	_refresh_pad()
	overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func comandi_grid_attivo() -> bool:
	return comandi_grid != null and is_instance_valid(comandi_grid)


# intro nuova: titolo, vignetta con la storia, schede dei comandi, bottoni. Il riquadro si allunga
# quanto serve. Per le schermate di fine (o livelli senza comandi.gd) torna il riquadro classico.
func _layout_intro(body: String, _unused: float) -> void:
	if comandi_grid_attivo():
		comandi_grid.queue_free()
	comandi_grid = null
	var scena := _level_scene()
	var nuovo := body != "" and Comandi.ha(scena)
	storia_panel.visible = nuovo
	tab_storia.visible = nuovo
	tab_comandi.visible = nuovo
	overlay_body.visible = not nuovo
	var bw := overlay_box.size.x
	var bh := 560.0
	if nuovo:
		var storia := Comandi.solo_storia(tr(body))
		storia_label.text = storia
		storia_label.size = Vector2(bw - 68 - 44, 10)
		var lh := font_med.get_height(18) + 3.0
		var sh := maxf(1, storia_label.get_line_count()) * lh
		storia_label.size.y = sh
		var y := 124.0
		tab_storia.position = Vector2(48, y)
		storia_panel.position = Vector2(34, y + 13)
		storia_panel.size = Vector2(bw - 68, sh + 30)
		storia_label.position = Vector2(22, 15)
		y = storia_panel.position.y + storia_panel.size.y + 14
		tab_comandi.position = Vector2(48, y)
		comandi_grid = Comandi.griglia(scena, bw - 68, font_bold, font_med, overlay_accent)
		comandi_grid.position = Vector2(34, y + 22)
		overlay_box.add_child(comandi_grid)
		y = comandi_grid.position.y + comandi_grid.size.y + 16
		overlay_buttons.position.y = y
		bh = y + 62 + 20
	else:
		overlay_buttons.position.y = bh - 96
	overlay_box.size.y = bh
	# se e' troppo alto per lo schermo (testi lunghi, inglese) si rimpicciolisce tutto insieme
	var k := minf(1.0, (H - 60.0) / bh) if nuovo else 1.0
	overlay_box.pivot_offset = Vector2(bw * 0.5, 0)
	overlay_box.scale = Vector2(k, k)
	overlay_box.position.y = 52.0 + maxf(0.0, (H - 56.0 - bh * k) * 0.5) if nuovo else H * 0.5 - bh * 0.5
	overlay_cloth.size.y = bh
	overlay_drop.size.y = bh + 12
	overlay_mat.set_shader_parameter("size", Vector2(bw, bh))


# le risposte si possono anche cliccare col mouse. Nei livelli dove il mouse muove la visuale
# il puntatore e' catturato e i clic non arrivano qui: li' restano solo i tasti.
func _cliccabile(p: Panel, key: int, mamma: bool) -> void:
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or overlay.visible:
			return
		p.accept_event()
		if mamma:
			# solo se c'e' davvero una domanda e le risposte si vedono (nel livello 2 bisogna guardare il telefono)
			if cur_answers.size() != 3 or not peek:
				return
		elif p.modulate.a < 0.9:
			return
		_press_key(key))


func _level_scene() -> String:
	var p := get_parent()
	if p != null and p.scene_file_path != "":
		return p.scene_file_path.get_file().get_basename()
	if p != null and p.get_script() != null:
		return (p.get_script() as Script).resource_path.get_file().get_basename()
	return ""


func _on_pad_changed(_on: bool) -> void:
	_refresh_pad()


# tastiera <-> controller: cambia le lettere sui tastini
func _refresh_pad() -> void:
	var pad: bool = Pad.in_uso
	for kc in key_caps:
		var panel: Panel = kc[0]
		var lbl: Label = kc[1]
		lbl.text = kc[3] if pad else kc[2]
		var st := (panel.get_theme_stylebox("panel") as StyleBoxFlat)
		var col: Color = kc[4]
		if pad and Pad.COLORI.has(kc[3]):
			col = Pad.COLORI[kc[3]]
		st.bg_color = col
	if comandi_grid_attivo() and pad_legend != null and is_instance_valid(pad_legend) and pad_legend.get_parent() == overlay_box:
		comandi_grid.visible = not pad
		pad_legend.visible = pad
	for oc in overlay_caps:
		if is_instance_valid(oc[0]):
			oc[0].visible = not pad or oc[1] == null
			if oc[1] != null:
				oc[1].visible = pad
	_refresh_answers()


# tema dal livello che ha creato l'HUD (cameriere3d.gd -> "cameriere", ...)
func _level_theme() -> String:
	var p := get_parent()
	if p != null and p.get_script() != null:
		var f: String = (p.get_script() as Script).resource_path.get_file().get_basename().replace("3d", "")
		if f == "lucifero":
			f = "inferno"
		elif f == "mamma_boss":
			f = "paradiso"
		if TEMI.has(f):
			return f
	return "mamma"


func _overlay_button(txt: String, key: int, primary: bool) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(270, 60)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", 22)
	var cap_w := 74.0 if key == KEY_ENTER or key == KEY_ESCAPE else 40.0
	var mk := func(bg: Color, border: Color, bwid: int, sh: float) -> StyleBoxFlat:
		var st := _style(bg, 18, border, bwid)
		st.content_margin_left = 18
		st.content_margin_right = cap_w + 22
		st.shadow_color = Color(0, 0, 0, 0.45)
		st.shadow_size = int(sh)
		st.shadow_offset = Vector2(0, 4)
		return st
	if primary:
		var ac := overlay_accent
		b.add_theme_stylebox_override("normal", mk.call(ac, ac.lightened(0.45), 2, 8))
		b.add_theme_stylebox_override("hover", mk.call(ac.lightened(0.15), ac.lightened(0.7), 3, 12))
		b.add_theme_stylebox_override("pressed", mk.call(ac.darkened(0.2), ac.lightened(0.45), 2, 3))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.9))
	else:
		var ac2 := overlay_accent
		b.add_theme_stylebox_override("normal", mk.call(Color(0.07, 0.06, 0.06, 0.88), Color(ac2.lightened(0.3), 0.6), 2, 6))
		b.add_theme_stylebox_override("hover", mk.call(Color(0.14, 0.11, 0.1, 0.95), ac2.lightened(0.5), 3, 10))
		b.add_theme_stylebox_override("pressed", mk.call(Color(0.04, 0.03, 0.03, 1.0), ac2, 2, 2))
		b.add_theme_color_override("font_color", Color(1, 0.93, 0.85))
		b.add_theme_color_override("font_hover_color", Color(1, 0.98, 0.94))
	b.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.02, 0.6))
	b.add_theme_constant_override("outline_size", 4 if primary else 0)
	# il tasto disegnato come un tastino della tastiera
	var cap := Panel.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := _style(Color(1, 1, 1, 0.92) if primary else Color(1, 0.93, 0.85, 0.12), 8, Color(0.55, 0.25, 0.08, 0.7) if primary else Color(1, 0.8, 0.6, 0.45), 1)
	cs.shadow_color = Color(0.3, 0.1, 0.0, 0.5) if primary else Color(0, 0, 0, 0.4)
	cs.shadow_size = 0
	cs.shadow_offset = Vector2(0, 3)
	cs.border_width_bottom = 3
	cap.add_theme_stylebox_override("panel", cs)
	cap.size = Vector2(cap_w, 34)
	cap.anchor_left = 1.0
	cap.anchor_right = 1.0
	cap.anchor_top = 0.5
	cap.anchor_bottom = 0.5
	cap.offset_left = -cap_w - 14
	cap.offset_right = -14
	cap.offset_top = -18
	cap.offset_bottom = 16
	b.add_child(cap)
	var kl := _label(cap, OS.get_keycode_string(key).to_upper().replace("ENTER", "INVIO").replace("ESCAPE", "ESC"), Vector2.ZERO, Vector2(cap_w, 31), 15,
		Color(0.45, 0.18, 0.05) if primary else Color(1, 0.9, 0.8))
	kl.autowrap_mode = TextServer.AUTOWRAP_OFF
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kl.add_theme_font_override("font", font_bold)
	kl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kl.offset_bottom = -3
	var pad_name := {KEY_ENTER: "A", KEY_ESCAPE: "B", KEY_R: "X"}.get(key, "") as String
	var ic: Control = null
	if pad_name != "":
		ic = Pad.icona(pad_name, 34.0)
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			ic.set_anchor(side, 0.5)
		ic.offset_left = -17.0
		ic.offset_right = 17.0
		ic.offset_top = -18.0
		ic.offset_bottom = 16.0
		cap.add_child(ic)
		ic.visible = Pad.in_uso
		kl.visible = not Pad.in_uso
	overlay_caps.append([kl, ic])
	b.pressed.connect(_press_key.bind(key))
	return b


# INIZIA (INVIO, spazio o il bottone) la prima volta: prima la scenetta, poi il livello.
# Durante la scenetta l'HUD si tiene tutti i tasti; alla fine "preme" INVIO per il livello.
func _input(event: InputEvent) -> void:
	# nei livelli col mouse nascosto (non quelli dove il mouse gira la visuale: li' e' catturato)
	# muovendo il mouse compare il puntatore, cosi' si possono cliccare le risposte alla mamma
	if event is InputEventMouseMotion and not overlay.visible and not get_tree().paused:
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and (event as InputEventMouseMotion).relative.length() > 2.0:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_mouse_auto = true
		if _mouse_auto:
			_mouse_fermo = 0.0
	if scenetta == null:
		return
	var ke := event as InputEventKey
	var mb := event as InputEventMouseButton
	if scenetta.attiva and not scenetta.auto:
		get_viewport().set_input_as_handled()
		var premuto := (ke != null and ke.pressed and not ke.echo) or (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT)
		if not premuto:
			return
		if scenetta.tasto(not (ke != null and ke.keycode == KEY_ESCAPE)):
			_lascia_invio = true
			_press_key(KEY_ENTER)
		return
	if ke == null:
		return
	var invio := ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_SPACE
	if _lascia_invio and invio:
		if not ke.pressed:
			_lascia_invio = false
		return
	if ke.pressed and not ke.echo and invio and overlay.visible and overlay_mood == "intro":
		var sc := _level_scene()
		if Scenette.ha(sc):
			# impostazione "Pausa per i dialoghi": Si' = livello fermo; No = vignette in basso mentre si gioca
			var ferma := int(Impostazioni.gfx.get("dialoghi", 1)) == 1 and OS.get_environment("SCENETTA_AUTO") == ""
			if ferma:
				get_viewport().set_input_as_handled()
				hide_overlay()
			scenetta.avvia(sc, not ferma)


func _press_key(key: int) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = down
		Input.parse_input_event(ev)


func hide_overlay() -> void:
	overlay.visible = false
	# si torna a giocare: il puntatore sparisce come prima (lo rimette la pausa se serve)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(delta: float) -> void:
	call_time += delta
	# puntatore per cliccare le risposte: sparisce dopo 2 secondi di mouse fermo
	if _mouse_auto and not get_tree().paused:
		_mouse_fermo += delta
		if overlay.visible or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			_mouse_auto = false
		elif _mouse_fermo > 2.0:
			_mouse_auto = false
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if overlay != null and overlay.visible:
		overlay_t += delta
		if overlay_mood == "win":
			var k := 1.0 + 0.045 * sin(overlay_t * 4.0)
			overlay_title.scale = Vector2(k, k)
		elif overlay_mood == "lose":
			overlay_title.rotation = sin(overlay_t * 30.0) * 0.04 * maxf(0.0, 1.0 - overlay_t * 1.5) + sin(overlay_t * 1.5) * 0.015
		else:
			overlay_title.scale = Vector2.ONE * (1.0 + 0.015 * sin(overlay_t * 2.5))
	shader_t += delta
	var vm := vignette.material as ShaderMaterial
	vm.set_shader_parameter("time", shader_t)
	vm.set_shader_parameter("sweat", sweat_v)
	status_label.text = status_text if status_text != "" else tr("In chiamata · %02d:%02d") % [int(call_time) / 60, int(call_time) % 60]
	for i in wave.size():
		var target := 4.0
		if voice:
			target = 4.0 + absf(sin(call_time * 9.0 + float(i) * 0.7) * cos(call_time * 3.3 + float(i) * 1.3)) * 30.0
		var b := wave[i]
		b.size.y = lerpf(b.size.y, target, minf(1.0, delta * 14.0))
		b.position.y = 104.0 - b.size.y * 0.5
	if notice_t > 0.0:
		notice_t -= delta
		notice_label.modulate.a = clampf(notice_t * 2.0, 0.0, 1.0)
	if reaction_t > 0.0:
		reaction_t -= delta
		reaction.modulate.a = clampf(reaction_t, 0.0, 1.0)
	if subtitle_t > 0.0:
		subtitle_t -= delta
		subtitle.modulate.a = clampf(subtitle_t * 2.0, 0.0, 1.0)
	if splash_t >= 0.0:
		splash_t += delta
		var sm := splash_rect.material as ShaderMaterial
		sm.set_shader_parameter("amount", clampf(splash_t * 8.0, 0.0, 1.0) * clampf(4.5 - splash_t, 0.0, 1.0))
		sm.set_shader_parameter("drip", clampf(splash_t * 0.35, 0.0, 1.0))
		if splash_t > 4.5:
			splash_t = -1.0
			splash_rect.visible = false
