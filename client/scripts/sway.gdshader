shader_type spatial;
// Wind for plants. Each one gets its own rhythm from where it stands, and gusts roll across the farm.

global uniform float wind;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.1;
uniform float stiff_height = 0.4; // parts below this stay still
varying vec2 spot;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	spot = VERTEX.xy + VERTEX.zz * vec2(0.7, 0.4) + own;
	float bend = max(VERTEX.y - stiff_height, 0.0);
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 1.0, sin(TIME * 0.45 - root.x * 0.16 + root.z * 0.07) + 0.4 * sin(TIME * 0.17 + own * 6.0));
	float pace = 1.1 + own * 0.9;
	vec2 lean = vec2(sin(TIME * pace + own * 6.283), 0.6 * sin(TIME * pace * 0.73 + own * 17.0));
	float flutter = sin(TIME * (4.0 + own * 2.0) + VERTEX.x * 5.0 + VERTEX.z * 4.0) * 0.18;
	VERTEX.xz += (lean + flutter) * gust * strength * wind * bend;
	COLOR.rgb *= 0.93 + 0.14 * own; // no two plants have quite the same green
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb * (0.82 + 0.36 * texture(grain, spot * 0.8).r + 0.2 * rim * rim);
	ROUGHNESS = 0.9;
}
