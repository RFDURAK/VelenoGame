shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.06, 0.48, 0.62, 0.28);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	VERTEX.y += sin(VERTEX.x * 1.4 + TIME * 1.3) * 0.04 + cos(VERTEX.z * 1.1 + TIME * 0.9) * 0.04;
}

void fragment() {
	vec2 p = UV * vec2(18.0, 36.0);
	float w = sin(p.x + TIME * 1.2 + sin(p.y * 0.7 + TIME)) * sin(p.y * 0.8 - TIME * 0.9);
	float sparkle = smoothstep(0.93, 1.0, w);
	ALBEDO = mix(water_color.rgb, foam_color.rgb, sparkle * 0.45);
	ALPHA = water_color.a + sparkle * 0.2;
	ROUGHNESS = 0.35;
	SPECULAR = 0.25;
}
