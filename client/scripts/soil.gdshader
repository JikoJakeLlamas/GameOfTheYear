shader_type spatial;
// Plowed earth. All tiles together look like one field: the furrows and the colors follow the place on the farm, not the tile.
// INSTANCE_CUSTOM: how wet the corners are, north-west, north-east, south-west and south-east.
// COLOR: r how much a crop shades the earth, g and b which sides have stones: north + 2 south, and west + 2 east, in thirds.

uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap;
varying vec3 at;
varying vec2 inside;  // 0 to 1 over the tile
varying float high;
varying flat vec4 wet;
varying flat vec3 marks;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inside = VERTEX.xz + 0.5;
	high = clamp((VERTEX.y - 0.05) / 0.06, 0.0, 1.0);
	wet = INSTANCE_CUSTOM;
	marks = COLOR.rgb;
	float lump = 0.012 * sin(at.x * 7.0 + 2.0 * sin(at.z * 5.0)) * sin(at.z * 6.0 + at.x * 2.0);
	VERTEX.y += lump;
}

vec3 earth(vec2 p) {
	return textureGrad(atlas, (vec2(2.0, 2.0) + 0.012 + fract(p / 3.0) * 0.976) / 4.0, dFdx(p) / 12.0, dFdy(p) / 12.0).rgb;
}

void fragment() {
	// The furrows are not quite straight. The picture has two to a meter, the same as the ridges.
	vec2 p = at.xz + vec2(0.0, 0.035 * sin(at.x * 1.1 + 0.6 * sin(at.z * 0.8)));
	float other = smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(at.x * 0.9 + sin(at.z * 0.7) * 1.4));
	vec3 color = mix(earth(p), earth(p + vec2(1.37, 1.5)), other);
	color = mix(vec3(dot(color, vec3(0.35, 0.5, 0.15))) * vec3(1.18, 1.0, 0.84), color, 0.78);
	color *= mix(vec3(0.72, 0.62, 0.57), vec3(1.38, 1.25, 1.1), high);
	color *= 1.0 + 0.09 * sin(at.x * 0.6 + 1.3 * sin(at.z * 0.45)) * sin(at.z * 0.8 + 2.0);
	// Shade under crops and beside the stones.
	vec2 near = abs(abs(inside - 0.5) - 0.24);
	color *= 1.0 - 0.42 * marks.r * (1.0 - smoothstep(0.03, 0.2, length(near)));
	vec2 sides = floor(marks.gb * 3.0 + 0.5);
	vec4 far = vec4(inside.y, 1.0 - inside.y, inside.x, 1.0 - inside.x) + 1.0 - vec4(mod(sides.x, 2.0), step(2.0, sides.x), mod(sides.y, 2.0), step(2.0, sides.y));
	color *= mix(0.55, 1.0, smoothstep(0.0, 0.2, min(min(far.x, far.y), min(far.z, far.w))));
	vec2 soft = clamp(inside + 0.1 * vec2(sin(at.z * 11.0), sin(at.x * 9.0)), 0.0, 1.0);
	float damp = smoothstep(0.15, 0.85, mix(mix(wet.x, wet.y, soft.x), mix(wet.z, wet.w, soft.x), soft.y));
	ALBEDO = color * mix(vec3(1.0), vec3(0.6, 0.56, 0.58), damp);
	ROUGHNESS = mix(1.0, 0.42, damp);
	SPECULAR = mix(0.0, 0.3, damp);
}
