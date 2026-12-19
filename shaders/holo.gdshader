shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec3 color_a : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 color_b : source_color = vec3(1.0, 0.15, 0.5);
uniform float energy = 2.0;
uniform float seed = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 10.0;
	float scan = 0.55 + 0.45 * sin(uv.y * 160.0 - t * 4.0);
	float bars = step(0.35, h(vec2(floor(uv.x * 14.0), floor(t * 0.7 + seed))));
	float glitch = step(0.96, h(vec2(floor(uv.y * 30.0), floor(t * 12.0))));
	vec3 c = mix(color_a, color_b, smoothstep(0.0, 1.0, uv.y + 0.2 * sin(t + uv.x * 3.0)));
	float edge = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x) * smoothstep(0.0, 0.08, uv.y) * smoothstep(1.0, 0.92, uv.y);
	float frame = 1.0 - edge;
	float a = (bars * 0.55 + frame * 1.2 + glitch * 0.8) * scan;
	ALBEDO = c * a * energy;
	ALPHA = clamp(a, 0.0, 1.0);
}
