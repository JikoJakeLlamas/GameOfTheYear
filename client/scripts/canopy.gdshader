shader_type spatial;
// Bunches of modelled leaves in their own colors. UV2 is the corner of a card that faces the camera; leaves with UV2 of zero are shapes of their own.

render_mode cull_disabled, specular_disabled, shadows_disabled;
uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap;
global uniform float wind;
uniform float strength = 0.1;
uniform float stiff_height = 0.4;
varying float whole;  // 1 for a leaf in one piece: the gaps between its fingers stay open

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	whole = UV2 == vec2(0.0) ? 1.0 : 0.0;
	vec3 root = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 1.0, sin(TIME * 0.45 - root.x * 0.16 + root.z * 0.07) + 0.4 * sin(TIME * 0.17 + own * 6.0));
	float pace = 1.1 + own * 0.9;
	vec2 lean = vec2(sin(TIME * pace + own * 6.283), 0.6 * sin(TIME * pace * 0.73 + own * 17.0));
	float flutter = sin(TIME * (3.0 + own * 2.0) + VERTEX.x * 5.0 + VERTEX.z * 4.0);
	float bend = max(VERTEX.y - stiff_height, 0.0);
	float turn = flutter * 0.05 * min(wind, 1.5);
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV2;
	mat3 model = mat3(MODEL_MATRIX);
	vec3 out_from = INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	VERTEX += transpose(model) * out_from / length(model[0]);
	VERTEX.xz += (lean + flutter * 0.18) * gust * strength * wind * bend;
	COLOR.rgb *= 0.94 + 0.12 * own;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb) / 0.2140;  // half gray leaves the picture as it is
	}
}

void fragment() {
	vec4 look = texture(leaves, UV);
	// Far away small gaps would eat the edges of the leaves.
	vec2 size = vec2(textureSize(leaves, 0));
	float level = 0.5 * log2(max(max(dot(dFdx(UV * size), dFdx(UV * size)), dot(dFdy(UV * size), dFdy(UV * size))), 1.0));
	vec3 leaf = look.rgb * COLOR.rgb * 1.75;
	ALBEDO = max(mix(vec3(dot(leaf, vec3(0.3, 0.55, 0.15))), leaf, 1.12), vec3(0.0));
	NORMAL = normalize(NORMAL);
	ALPHA = look.a * (1.0 + max(level, 0.0) * (whole > 0.5 ? 0.0 : 0.22));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
}
