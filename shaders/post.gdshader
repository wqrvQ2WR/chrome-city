shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float aberration = 0.0014;
uniform float hurt = 0.0;
uniform float slow = 0.0;
uniform float time_s = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float ab = aberration + slow * 0.003 + hurt * 0.005;
	vec3 col;
	col.r = texture(screen_tex, uv + c * ab * 2.0).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - c * ab * 2.0).b;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, col * vec3(0.86, 0.97, 1.14), 1.0 - smoothstep(0.0, 0.5, l));
	col = mix(col, col * vec3(1.1, 0.95, 1.0), smoothstep(0.4, 1.0, l));
	col *= 0.975 + 0.025 * sin(uv.y * 1100.0);
	col += (h(uv * vec2(1920.0, 1080.0) + time_s) - 0.5) * 0.03;
	float v = smoothstep(0.95, 0.25, length(c) * 1.25);
	col *= mix(0.55, 1.0, v);
	col = mix(col, col * vec3(1.7, 0.3, 0.4), hurt * smoothstep(0.2, 0.9, length(c) * 1.4));
	col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.7, 0.95, 1.25), slow * 0.4);
	COLOR = vec4(col, 1.0);
}
