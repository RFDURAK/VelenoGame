shader_type canvas_item;
// Ekran kenarlarını hafifçe karartır, ortaya odak verir.

uniform float strength = 0.38;
uniform vec4 tint : source_color = vec4(0.0, 0.05, 0.15, 1.0);

void fragment() {
	vec2 d = (UV - vec2(0.5, 0.48)) * vec2(1.0, 0.75);
	float v = smoothstep(0.32, 0.78, length(d) * 1.35);
	COLOR = vec4(tint.rgb, v * strength);
}
