shader_type spatial;
// Stilize (cel) gölgelendirme: iki kademeli ışık, yumuşak kenar ışığı.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float emission_strength = 0.0;
uniform float rim_strength = 0.22;
uniform float shade_floor = 0.38;

void fragment() {
	ALBEDO = albedo.rgb;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = albedo.rgb * emission_strength + albedo.rgb * smoothstep(0.55, 0.85, rim) * rim_strength;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.05, 0.05, ndl);
	float shade = mix(shade_floor, 1.0, lit * ATTENUATION);
	float top = smoothstep(0.55, 0.62, ndl) * 0.15 * ATTENUATION;
	DIFFUSE_LIGHT += (shade + top) * LIGHT_COLOR / PI * 0.62;
}
