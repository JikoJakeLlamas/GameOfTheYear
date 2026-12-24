// How things made with MeshKit look up close. The alpha of a vertex color says what it is made of:
// 1 is painted, 0.75 leafy, 0.82 small leaves, 0.5 stony and 0 a lamp.
// Seen up close: 0.92 roof tiles, 0.35, 0.3 and 0.25 wood with its grain along x, y or z, 0.2 plaster, 0.15 bark, 0.62 fur and feathers, 0.44 scuffed ground, 0.48 checkered cloth, 0.54 plain cloth.

uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

bool made_of(float alpha, float id) {
	return abs(alpha - id) < 0.018;
}

// The part of the texture for one thing. The second look, a little lower, gives grooves a lit and a dark side.
float worn(vec2 at, vec4 pick, float relief) {
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	float here = dot(textureGrad(detail, at, dx, dy), pick);
	float below = dot(textureGrad(detail, at + vec2(0.004, 0.007), dx, dy), pick);
	return here - 0.5 + (here - below) * relief;
}

vec3 textured(vec4 color, vec3 spot, vec3 side) {
	bool flat_top = side.y > max(side.x, side.z);
	vec2 at = flat_top ? spot.xz : side.x > side.z ? spot.zy : spot.xy;
	at.y = flat_top ? at.y : -at.y;
	if (color.a > 0.12 && color.a < 0.4) {
		if (made_of(color.a, 0.2)) {
			// Plaster: stains, small cracks, and damp near the ground.
			float mark = worn(at * 0.55, vec4(0.0, 1.0, 0.0, 0.0), 0.9);
			float damp = smoothstep(0.75, 0.2, spot.y + mark * 0.5) * step(side.y, 0.5);
			return color.rgb * (1.0 + 0.5 * mark) * mix(vec3(1.0), vec3(0.78, 0.76, 0.64), damp * 0.6);
		}
		if (made_of(color.a, 0.15)) {
			return color.rgb * (1.25 + 1.1 * worn(vec2(side.x > side.z ? spot.z : spot.x, spot.y * 0.4) * 1.3, vec4(0.0, 0.0, 0.0, 1.0), 1.0));
		}
		vec2 along = made_of(color.a, 0.35) ? vec2(spot.x, spot.y + spot.z) : made_of(color.a, 0.3) ? vec2(spot.y, spot.x + spot.z) : vec2(spot.z, spot.x + spot.y);
		return color.rgb * (1.04 + 0.95 * worn(along * vec2(0.55, 1.1), vec4(1.0, 0.0, 0.0, 0.0), 1.0));
	}
	if (made_of(color.a, 0.92)) {
		// Tiles bleached by the sun, with a little moss in the damp spots.
		float wear = worn(vec2(side.x > side.z ? spot.z : spot.x, spot.y) * vec2(0.8, 0.6), vec4(0.0, 0.0, 1.0, 0.0), 0.7);
		float moss = smoothstep(0.66, 0.8, texture(surface, vec2(side.x > side.z ? spot.z : spot.x, spot.y) * 0.4).a + wear * 0.3);
		return mix(color.rgb * (1.0 + 0.7 * wear), vec3(0.2, 0.3, 0.06) * (1.0 + wear), moss * 0.32);
	}
	if (made_of(color.a, 0.54)) {
		return color.rgb * (1.0 + 0.16 * worn(at * vec2(7.0, 3.5), vec4(0.0, 0.0, 0.0, 1.0), 0.4));
	}
	if (made_of(color.a, 0.48)) {
		vec2 lines = smoothstep(0.2, 0.26, abs(fract(at * 15.0) - 0.5));
		vec2 thin = smoothstep(0.03, 0.05, abs(fract(at * 15.0 + 0.5) - 0.5));
		return color.rgb * (0.56 + 0.24 * (lines.x + lines.y)) + 0.05 * (2.0 - thin.x - thin.y);
	}
	if (made_of(color.a, 0.44)) {
		return color.rgb * (1.0 + 0.35 * worn(at * 0.9, vec4(0.0, 1.0, 0.0, 0.0), 0.8));
	}
	if (made_of(color.a, 0.62)) {
		return color.rgb * (1.02 + 0.26 * worn(at * vec2(3.2, 1.3), vec4(0.0, 0.0, 0.0, 1.0), 0.6));
	}
	bool small = made_of(color.a, 0.82);
	bool leafy = color.a > 0.65 && color.a < 0.85;
	bool stony = color.a > 0.4 && color.a < 0.6;
	at *= small ? vec2(0.66) : leafy ? vec2(0.4) : stony ? vec2(0.42) : flat_top ? vec2(0.45) : vec2(0.9, 0.35);
	vec4 look = texture(surface, at);
	if (leafy) {
		// Sunlit leaves turn yellow, the ones in the shade blue.
		vec3 shade = color.rgb * (0.22 + 0.75 * color.rgb) + vec3(0.0, 0.0, 0.012);
		return mix(shade, color.rgb * vec3(1.32, 1.14, 1.0), smoothstep(0.1, 0.85, look.r));
	}
	return color.rgb * (stony ? 0.5 + look.b : 0.91 + 0.18 * look.a);
}
