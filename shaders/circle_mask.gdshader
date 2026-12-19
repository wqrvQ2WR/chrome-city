shader_type canvas_item;

void fragment() {
	vec2 c = UV - 0.5;
	float d = length(c);
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb, smoothstep(0.5, 0.485, d) * 0.92);
}
