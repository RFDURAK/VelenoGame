shader_type spatial;
// Deniz tabanı: renk lekeleri + kayan ışık desenleri (kostik)

uniform vec4 deep_color : source_color = vec4(0.06, 0.26, 0.36, 1.0);
uniform vec4 light_color : source_color = vec4(0.12, 0.42, 0.48, 1.0);
uniform float caustic_strength = 0.22;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float caustic(vec2 p, float t) {
	float c = 0.0;
	vec2 q = p;
	for (int i = 0; i < 3; i++) {
		q += vec2(sin(q.y * 1.3 + t * 0.7), cos(q.x * 1.1 - t * 0.6)) * 0.6;
		c += abs(sin(q.x * 1.7) * cos(q.y * 1.7));
	}
	return pow(1.0 - clamp(c / 3.0, 0.0, 1.0), 4.0);
}

void fragment() {
	vec2 p = world_pos.xz;
	float blot = sin(p.x * 0.35 + sin(p.y * 0.4)) * cos(p.y * 0.3 - p.x * 0.2) * 0.5 + 0.5;
	vec3 col = mix(deep_color.rgb, light_color.rgb, blot * 0.7);
	ALBEDO = col;
	float c = caustic(p * 1.2, TIME);
	EMISSION = vec3(0.7, 0.95, 1.0) * c * caustic_strength;
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
}
