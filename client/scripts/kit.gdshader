shader_type spatial;
// Every model made with MeshKit. Lamps glow at night.

#include "res://scripts/surface.gdshaderinc"
global uniform float night;
varying vec3 spot; // on the model, so the pattern moves along with it
varying vec3 side;

void vertex() {
	spot = VERTEX;
	side = abs(NORMAL);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = textured(COLOR, spot, side) * (1.0 + 0.22 * rim * rim * rim);
	ROUGHNESS = 0.9;
	EMISSION = COLOR.rgb * (1.0 - step(0.1, COLOR.a)) * night;
}
