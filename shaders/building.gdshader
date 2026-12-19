shader_type spatial;
render_mode cull_back;

uniform vec3 tint : source_color = vec3(0.06, 0.07, 0.12);
uniform float seed = 1.0;
uniform float density = 0.42;
uniform float cell_w = 2.3;
uniform float cell_h = 3.0;

varying vec3 wp;
varying vec3 wn;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.7) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float side = step(0.5, abs(wn.x));
	float u = mix(wp.x, wp.z, side);
	vec2 g = vec2(u / cell_w, wp.y / cell_h);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float win = step(0.16, f.x) * step(f.x, 0.84) * step(0.18, f.y) * step(f.y, 0.82);
	float wall = 1.0 - step(0.6, abs(wn.y));
	win *= wall;
	float on = step(1.0 - density, h21(id));
	float rare = step(0.992, h21(id + 7.0));
	float pal = h21(id + 3.0);
	vec3 col = pal < 0.34 ? vec3(0.0, 0.9, 1.0) : pal < 0.58 ? vec3(1.0, 0.14, 0.45) : pal < 0.78 ? vec3(1.0, 0.68, 0.22) : pal < 0.92 ? vec3(0.62, 0.42, 1.0) : vec3(0.88, 0.94, 1.0);
	// 층별 띠 (밝은 층)
	float band = step(0.93, h21(vec2(id.y, 4.0))) * 0.6;
	ALBEDO = tint * (1.0 + 0.5 * (1.0 - win)) * 1.6;
	vec3 street = mix(vec3(0.0, 0.45, 0.6), vec3(0.6, 0.06, 0.4), h21(floor(wp.xz / 24.0))) * exp(-wp.y / 16.0) * 0.55 * wall;
	RIM = 0.5;
	RIM_TINT = 0.6;
	METALLIC = 0.75;
	ROUGHNESS = mix(0.4, 0.15, win * on);
	EMISSION = col * win * (on * (1.2 + rare * 2.6) + band * 0.5) + street;
}
