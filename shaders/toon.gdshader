shader_type spatial;
// Stilize (cel) gölgelendirme:
// - iki kademeli ışık; gölge tarafı soğuk maviye, ışık tarafı sıcağa çalar
// - yere yaklaştıkça hafif koyulaşma (sahte köşe gölgesi / AO)
// - yumuşak boya dokusu hissi için çok hafif renk dalgalanması
// - kenar ışığı (rim)

uniform vec4 albedo : source_color = vec4(1.0);
uniform float emission_strength = 0.0;
uniform float rim_strength = 0.22;
uniform float shade_floor = 0.38;
uniform vec3 shadow_tint : source_color = vec3(0.62, 0.72, 1.0);
uniform vec3 light_tint : source_color = vec3(1.0, 0.97, 0.9);
uniform float ao_height = 1.1;
uniform float paint_strength = 0.06;

varying vec3 world_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
	               mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
	               mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float paint = (noise(world_pos * 3.0) - 0.5) * 2.0 * paint_strength;
	float ao = mix(0.72, 1.0, smoothstep(0.0, ao_height, world_pos.y));
	vec3 base = albedo.rgb * (1.0 + paint) * ao;
	ALBEDO = base;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = albedo.rgb * emission_strength + base * smoothstep(0.55, 0.85, rim) * rim_strength;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.05, 0.08, ndl) * ATTENUATION;
	vec3 shade = mix(shadow_tint * shade_floor, light_tint, lit);
	float top = smoothstep(0.55, 0.62, ndl) * 0.12 * ATTENUATION;
	DIFFUSE_LIGHT += (shade + top) * LIGHT_COLOR / PI * 0.62;
}
