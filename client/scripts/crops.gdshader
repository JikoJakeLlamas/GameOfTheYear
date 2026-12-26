shader_type spatial;
// Crops, made by tools/art/make_crops.gd. The alpha of a color is how much it shines: 0 a leaf, 1 a tomato.

render_mode cull_disabled;
global uniform float wind;
varying float gloss;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 1.0, sin(TIME * 0.45 - root.x * 0.16 + root.z * 0.07) + 0.4 * sin(TIME * 0.17 + own * 6.0));
	float t = TIME * (1.1 + own * 0.9) + VERTEX.x * 4.0 + VERTEX.z * 3.0;
	VERTEX.xz += vec2(sin(t + own * 6.283), 0.6 * sin(t * 0.73 + own * 17.0)) * 0.12 * gust * wind * max(VERTEX.y - 0.17, 0.0);
	gloss = COLOR.a;
	COLOR.rgb *= 0.96 + 0.1 * own;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	vec3 side = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(mix(side, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.22 * (1.0 - gloss)));  // light comes through leaves
	ALBEDO = COLOR.rgb * (FRONT_FACING ? 1.0 : 0.82);
	ROUGHNESS = mix(0.75, 0.24, gloss);
	SPECULAR = mix(0.18, 0.55, gloss);
}
