shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Dönen girdap: sarmal köpük bantları, ortası koyu çukur

uniform float fade = 1.0;
uniform float spin = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = a * 3.0 + log(r + 0.05) * 6.0 + spin;
	float bands = smoothstep(0.35, 1.0, sin(swirl) * 0.5 + 0.5);
	float edge = 1.0 - smoothstep(0.75, 1.0, r);
	float hole = smoothstep(0.0, 0.35, r);
	vec3 deep = vec3(0.02, 0.18, 0.3);
	vec3 water = vec3(0.15, 0.6, 0.75);
	vec3 foam = vec3(0.85, 1.0, 1.0);
	vec3 col = mix(deep, water, hole);
	col = mix(col, foam, bands * hole * 0.8);
	ALBEDO = col;
	ALPHA = edge * fade * mix(0.95, 0.75, hole) * (0.55 + 0.45 * bands);
}
