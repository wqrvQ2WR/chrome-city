shader_type spatial;
render_mode depth_draw_opaque;

uniform float pitch = 76.0;
uniform float road = 18.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rx = mod(wp.x, pitch);
	float rz = mod(wp.z, pitch);
	float dx = abs(rx - pitch * 0.5);
	float dz = abs(rz - pitch * 0.5);
	bool inx = dx < road * 0.5;
	bool inz = dz < road * 0.5;
	float a = 0.0;
	vec3 col = vec3(0.0);
	float em = 0.0;
	float rough = 0.5;
	if (!(inx || inz)) {
		a = 1.0;
		float tile = step(0.97, fract(wp.x / 3.0)) + step(0.97, fract(wp.z / 3.0));
		col = vec3(0.055, 0.055, 0.08) + 0.03 * tile;
		rough = 0.55;
		// 연석에 은은한 네온 띠
		float curb_x = step(pitch * 0.5 + road * 0.5, rx) * step(rx, pitch * 0.5 + road * 0.5 + 0.25) + step(pitch * 0.5 - road * 0.5 - 0.25, rx) * step(rx, pitch * 0.5 - road * 0.5);
		float curb_z = step(pitch * 0.5 + road * 0.5, rz) * step(rz, pitch * 0.5 + road * 0.5 + 0.25) + step(pitch * 0.5 - road * 0.5 - 0.25, rz) * step(rz, pitch * 0.5 - road * 0.5);
		float curb = max(curb_x, curb_z);
		col = mix(col, vec3(0.0, 0.5, 0.6), curb * 0.5);
		em = curb * 0.6;
	} else if (inx && !inz) {
		float dash = step(0.5, fract(wp.z / 7.0));
		float c = step(dx, 0.16) * dash;
		float e = step(abs(dx - (road * 0.5 - 1.3)), 0.1);
		float m = max(c, e);
		a = m * 0.95;
		col = c > 0.5 ? vec3(0.95, 0.85, 0.3) : vec3(0.85, 0.9, 0.95);
		rough = 0.35;
	} else if (inz && !inx) {
		float dash = step(0.5, fract(wp.x / 7.0));
		float c = step(dz, 0.16) * dash;
		float e = step(abs(dz - (road * 0.5 - 1.3)), 0.1);
		float m = max(c, e);
		a = m * 0.95;
		col = c > 0.5 ? vec3(0.95, 0.85, 0.3) : vec3(0.85, 0.9, 0.95);
		rough = 0.35;
	} else {
		// 교차로 횡단보도
		float zx = step(road * 0.5 - 2.2, dx) * step(dx, road * 0.5 + 0.0);
		float zz = step(road * 0.5 - 2.2, dz) * step(dz, road * 0.5 + 0.0);
		float stripe_x = step(0.5, fract(wp.z / 1.2)) * zx * step(dz, road * 0.5 - 2.4);
		float stripe_z = step(0.5, fract(wp.x / 1.2)) * zz * step(dx, road * 0.5 - 2.4);
		a = max(stripe_x, stripe_z) * 0.8;
		col = vec3(0.85, 0.9, 0.95);
		rough = 0.35;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.2;
	EMISSION = vec3(0.0, 0.9, 1.0) * em;
	ALPHA = a;
}
