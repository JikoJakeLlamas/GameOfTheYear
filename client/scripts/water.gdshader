shader_type spatial;
// Ponds, the lake and the fountain. Vertex color r is 1 at the shore and 0 in the middle.

uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.12, 0.45, 0.62);
uniform vec3 shallow : source_color = vec3(0.36, 0.75, 0.82);
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float one = texture(surface, spot * 0.16 + vec2(TIME * 0.012, TIME * 0.008)).a;
	float two = texture(surface, spot * 0.21 - vec2(TIME * 0.01, -TIME * 0.013) + 0.4).a;
	float shore = COLOR.r;
	vec3 color = mix(deep, shallow, clamp(shore * 0.9 + (one - 0.5) * 0.5 + 0.1, 0.0, 1.0));
	float ripple = 1.0 - smoothstep(0.0, 0.035, abs(one - two));
	color += ripple * 0.13 * (1.0 - shore * 0.5);
	float foam = smoothstep(0.8, 0.9, shore + (two - 0.5) * 0.35 + 0.05 * sin(TIME * 0.9 + spot.x));
	ALBEDO = mix(color, vec3(0.9, 0.97, 1.0), foam * 0.75);
	ROUGHNESS = 0.25;
	SPECULAR = 0.4;
}
