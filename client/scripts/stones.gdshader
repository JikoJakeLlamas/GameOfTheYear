shader_type spatial;
// The stones around a field, made by tools/art/make_crops.gd. Cracks and spots come from the rock in the picture of all buildings.

uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap;
varying vec3 at;
varying vec3 side;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs(mat3(MODEL_MATRIX) * NORMAL);
	COLOR.rgb *= 0.9 + 0.2 * fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	vec2 p = (side.y > 0.6 ? at.xz : side.x > side.z ? at.zy : at.xy) * 1.5;
	vec3 rock = textureGrad(atlas, (vec2(3.0, 2.0) + 0.012 + fract(p) * 0.976) / 4.0, dFdx(p) / 4.0, dFdy(p) / 4.0).rgb;
	vec3 plain = OUTPUT_IS_SRGB ? vec3(0.7, 0.67, 0.62) : vec3(0.45, 0.41, 0.34);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), rock / plain, 0.9);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
