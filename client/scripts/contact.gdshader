shader_type spatial;
// Soft shade where things meet the ground, so nothing seems to float.
render_mode unshaded, depth_draw_never, shadows_disabled;

void fragment() {
	vec2 out_from = abs(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.03, 0.08, 0.05);
	ALPHA = 0.5 * (1.0 - smoothstep(0.5, 1.0, out_from.x)) * (1.0 - smoothstep(0.5, 1.0, out_from.y));
}
