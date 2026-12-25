shader_type spatial;
// Crops made in Blender (tools/blender/crops.py). They lean in the wind like everything else that grows.

render_mode cull_disabled, specular_disabled;
uniform sampler2D plants : source_color, repeat_disable, filter_linear_mipmap;
uniform float strength = 0.1;
uniform float stiff_height = 0.17;
global uniform float wind;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float gust = 0.45 + 0.55 * smoothstep(-0.2, 1.0, sin(TIME * 0.45 - root.x * 0.16 + root.z * 0.07) + 0.4 * sin(TIME * 0.17 + own * 6.0));
	float pace = 1.1 + own * 0.9;
	vec2 lean = vec2(sin(TIME * pace + own * 6.283), 0.6 * sin(TIME * pace * 0.73 + own * 17.0));
	VERTEX.xz += lean * gust * strength * wind * max(VERTEX.y - stiff_height, 0.0);
	NORMAL = normalize(mix(NORMAL * sign(NORMAL.y + 0.001), vec3(0.0, 1.0, 0.0), 0.35)); // light comes through leaves
	COLOR.rgb *= 0.94 + 0.12 * own;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = texture(plants, UV).rgb * COLOR.rgb * 1.12;
	ROUGHNESS = 1.0;
}
