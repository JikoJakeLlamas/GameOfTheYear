shader_type spatial;
// Wind for plants. Each one gets its own rhythm from where it stands, and gusts roll across the farm.

global uniform float wind;
uniform float strength = 0.1;
uniform float stiff_height = 0.4; // parts below this stay still

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float bend = max(VERTEX.y - stiff_height, 0.0);
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 1.0, sin(TIME * 0.45 - root.x * 0.16 + root.z * 0.07) + 0.4 * sin(TIME * 0.17 + own * 6.0));
	float pace = 1.1 + own * 0.9;
	vec2 lean = vec2(sin(TIME * pace + own * 6.283), 0.6 * sin(TIME * pace * 0.73 + own * 17.0));
	float flutter = sin(TIME * (4.0 + own * 2.0) + VERTEX.x * 5.0 + VERTEX.z * 4.0) * 0.18;
	VERTEX.xz += (lean + flutter) * gust * strength * wind * bend;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
