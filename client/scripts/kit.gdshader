shader_type spatial;
// Every model made with MeshKit. Colors with no alpha are lights: they glow at night.

global uniform float night;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 spot; // on the model, so the pattern moves along with it
varying vec3 side;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	spot = VERTEX;
	side = abs(NORMAL);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	// A little unevenness, like brush strokes, and a soft light along the outline.
	vec2 flat_spot = side.y > max(side.x, side.z) ? spot.xz : side.x > side.z ? spot.zy : spot.xy;
	float rough = texture(grain, flat_spot * (side.y > 0.8 ? vec2(0.45) : vec2(0.9, 0.35))).r;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * (0.91 + 0.18 * rough + 0.22 * rim * rim * rim);
	ROUGHNESS = 0.9;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * night;
}
