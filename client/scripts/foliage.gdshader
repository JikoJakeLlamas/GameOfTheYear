shader_type spatial;
// Bunches of painted leaves or blossoms. Each is a card around one point of the plant that always faces the camera,
// but is lit like a part of the round crown. UV is the picture, UV2 the corner of the card in meters.

render_mode cull_disabled, specular_disabled, shadows_disabled;  // the picture has its own shade; real ones would cut the cards
uniform sampler2D paint : repeat_disable, filter_linear_mipmap;
global uniform float wind;
uniform float strength = 0.1;
uniform float stiff_height = 0.4;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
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
	COLOR.rgb *= 0.92 + 0.16 * own;
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	vec4 look = texture(paint, UV);
	bool blooms = COLOR.r > COLOR.g;
	vec3 dark = COLOR.rgb * (blooms ? vec3(0.42, 0.2, 0.3) : vec3(0.26, 0.38, 0.36));
	vec3 bright = blooms ? min(COLOR.rgb * 1.25 + 0.05, vec3(1.0)) : COLOR.rgb * vec3(1.4, 1.22, 0.95);
	ALBEDO = mix(dark, bright, smoothstep(0.1, 0.98, look.r));
	NORMAL = normalize(NORMAL);
	ALPHA = look.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 1.0;
}
