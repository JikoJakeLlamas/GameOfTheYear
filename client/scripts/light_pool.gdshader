shader_type spatial;
// Lamplight on the ground. Much cheaper than real lights.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

global uniform float night;

void fragment() {
	float reach = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.72, 0.36) * reach * reach * 0.5 * night;
}
