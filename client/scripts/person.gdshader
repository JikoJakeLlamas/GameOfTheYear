shader_type spatial;
// People. A vertex knows which part of the person it is (red) and how much light gets there (green);
// the palette gives each part its color and what it is made of, so everyone shares the same models.
// The face is painted from masks: eyes, brows, lips and make-up can each have any color.

uniform vec4 palette[17];
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray face : repeat_disable, filter_linear_mipmap;
uniform vec3 print_color;
uniform float broad; // how much further out the arms are than usual
uniform bool gown = false; // the skirt has the same print as the top
uniform vec3 iris;
uniform vec3 lips;
uniform vec4 blush;
uniform vec4 shadow;
uniform float glam;
uniform float freckles;
uniform float open = 1.0; // the eyes
uniform bool bends = false; // the light copies for far away: bent here, not by the engine
uniform vec4 bones[33]; // three rows for each bone
varying vec3 spot; // where the skin was before the bones moved it, so patterns stay in place
varying float ahead; // how much this part of the body faces forward
varying flat int stuff;
varying vec3 dye;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	if (bends) {
		ivec4 which = ivec4(CUSTOM0 * 255.0 + 0.5) * 3;
		vec4 weight = CUSTOM1 / dot(CUSTOM1, vec4(1.0));
		vec4 x = vec4(0.0);
		vec4 y = vec4(0.0);
		vec4 z = vec4(0.0);
		for (int i = 0; i < 4; i++) {
			x += bones[which[i]] * weight[i];
			y += bones[which[i] + 1] * weight[i];
			z += bones[which[i] + 2] * weight[i];
		}
		vec4 at = vec4(VERTEX, 1.0);
		VERTEX = vec3(dot(x, at), dot(y, at), dot(z, at));
		NORMAL = normalize(vec3(dot(x.xyz, NORMAL), dot(y.xyz, NORMAL), dot(z.xyz, NORMAL)));
	}
	vec4 part = palette[int(COLOR.r * 255.0 + 0.5)];
	stuff = int(part.a + 0.5);
	dye = part.rgb * mix(1.0, COLOR.g, stuff == 1 || stuff == 2 ? 0.6 : 1.0);
	spot = vec3(UV, UV2.x);
	ahead = UV2.y;
	if (stuff == 2) {
		// A face is lit like something rounder than it is, which keeps hard shadows off it.
		NORMAL = normalize(mix(NORMAL, normalize(spot - vec3(0.0, 1.5, -0.06)), 0.7));
	}
}

// Around the body, or around an arm: x in meters along the cloth, y up.
vec2 on_cloth() {
	float x = abs(spot.x);
	float middle = 0.152 + broad + (1.222 - spot.y) * 0.365;
	if (spot.y > 0.78 && x > 0.128 + broad + (1.24 - spot.y) * 0.2) {
		return vec2(atan(x - middle, spot.z) * 0.05, spot.y);
	}
	float waist = gown ? smoothstep(0.86, 0.97, spot.y) : 1.0; // flatter than a circle above it, a skirt below
	return vec2(atan(spot.x, spot.z * mix(1.05, 1.55, waist)) * mix(0.19, 0.125, waist), spot.y);
}

vec3 printed(vec3 color, vec2 at) {
	if (stuff == 5) {
		return mix(color, print_color, smoothstep(0.42, 0.48, abs(fract(at.y / 0.044) - 0.5) * 2.0));
	}
	if (stuff == 6) {
		vec2 wide = smoothstep(0.44, 0.5, abs(fract(at / 0.056) - 0.5) * 2.0);
		vec2 thin = 1.0 - smoothstep(0.05, 0.1, abs(fract(at / 0.056 + 0.5) - 0.5) * 2.0);
		return mix(color * (0.62 + 0.25 * (wide.x + wide.y)), print_color, 0.42 * max(thin.x, thin.y));
	}
	vec2 cell = at / (stuff == 7 ? 0.034 : 0.056);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 p = fract(cell) - 0.5;
	if (stuff == 7) {
		return mix(color, print_color, 1.0 - smoothstep(0.2, 0.25, length(p)));
	}
	float r = length(p);
	float petals = 0.2 + 0.09 * cos(atan(p.y, p.x) * 5.0);
	color = mix(color, print_color, 1.0 - smoothstep(petals, petals + 0.04, r));
	return mix(color, vec3(0.95, 0.72, 0.25), 1.0 - smoothstep(0.075, 0.105, r));
}

void fragment() {
	vec3 color = dye;
	float rough = 0.85;
	float glow = 0.0;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 3.0);
	if (stuff == 2) {
		vec2 at = vec2((spot.x + 0.17) / 0.34, 1.0 - (spot.y - 1.36) / 0.34);
		// Closing the eyes squeezes that part of the picture onto the lower lid.
		vec2 blink = vec2(at.x, 0.585 + (at.y - 0.585) / max(open, 0.06));
		vec4 eyes = texture(face, vec3(blink, 0.0));
		vec4 paint = texture(face, vec3(at, 1.0));
		vec4 more = texture(face, vec3(at, 2.0));
		vec4 lids = texture(face, vec3(blink, 2.0));
		float front = smoothstep(0.05, 0.3, ahead);
		eyes *= front * step(abs(blink.y - 0.55), 0.14);
		paint *= front;
		color = mix(color, blush.rgb, paint.g * blush.a);
		color = mix(color, color * vec3(0.66, 0.47, 0.38), more.b * freckles * front);
		color = mix(color, shadow.rgb, paint.b * shadow.a);
		color = mix(color, lips, paint.r * 0.9);
		color = mix(color, color * vec3(0.5, 0.3, 0.28), more.r * front * mix(open, 1.0, step(at.y, 0.72)) );
		color += vec3(0.5) * more.a * step(0.7, at.y) * front;
		color = mix(color, palette[3].rgb, paint.a * 0.92);
		vec3 eye = mix(vec3(0.985, 0.975, 0.96) * mix(0.8, 1.0, smoothstep(0.47, 0.53, at.y)), mix(iris * 1.45 + 0.05, iris * 0.42, lids.a), eyes.g);
		color = mix(color, eye, eyes.r);
		color = mix(color, vec3(0.09, 0.055, 0.05), max(eyes.b, lids.g * glam * front * step(abs(blink.y - 0.55), 0.17)));
		color = mix(color, vec3(1.0), eyes.a);
		glow = eyes.r * 0.12;
		rough = mix(0.62, 0.25, eyes.r);
	} else if (stuff == 1) {
		rough = 0.62;
	} else if (stuff == 3) {
		// Fine strands, and the ring of light that healthy hair has.
		float turn = atan(spot.x, spot.z + 0.02);
		float strands = texture(detail, vec2(turn * 1.6, spot.y * 0.28)).a - 0.5;
		vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float ring = dot(NORMAL, normalize(VIEW + up * 0.9));
		color *= 0.94 + 0.34 * strands;
		color += (color * 0.9 + 0.055) * smoothstep(0.86, 0.99, ring + strands * 0.12) * 0.62;
		rough = 0.55;
	} else if (stuff >= 4 && stuff <= 8) {
		vec2 at = on_cloth();
		if (stuff > 4) {
			color = printed(color, at);
		}
		color *= 1.0 + 0.1 * (texture(detail, at * 2.4).g - 0.5);
		rough = 0.95;
	} else if (stuff == 9) {
		// Denim: a slanted weave, paler where it is worn.
		vec2 at = vec2(atan(abs(spot.x) - 0.086, spot.z) * 0.07, spot.y);
		float weave = texture(detail, vec2(at.x + at.y * 0.4, at.y) * vec2(9.0, 5.0)).g - 0.5;
		float worn = smoothstep(0.3, 1.0, ahead) * (exp(-pow((spot.y - 0.62) / 0.12, 2.0)) + 0.5 * exp(-pow((spot.y - 0.42) / 0.05, 2.0)));
		color = mix(color, color * 1.25 + 0.05, worn * 0.4) * (1.0 + 0.24 * weave);
		rough = 0.95;
	} else if (stuff == 10) {
		rough = 0.36;
		color *= 1.0 + 0.1 * (texture(detail, spot.xz * 3.0 + spot.y).g - 0.5);
	} else if (stuff == 11) {
		// Woven straw: rings on the brim, a weave on the crown.
		float r = length(spot.xz + vec2(0.0, 0.022));
		float turn = atan(spot.x, spot.z + 0.022);
		float rows = (spot.y > 1.66 ? spot.y : r) * 130.0;
		color *= 0.93 + 0.09 * sin(rows * 6.28) + 0.05 * sin(turn * 110.0 + floor(rows) * 3.14);
	} else if (stuff == 12) {
		rough = 0.22;
		glow = 0.12;
	}
	if (stuff == 1 || stuff == 2) {
		glow = max(glow, 0.07);
	}
	color *= 1.0 + 0.2 * rim;
	ALBEDO = OUTPUT_IS_SRGB ? color : to_linear(color);
	EMISSION = ALBEDO * glow;
	ROUGHNESS = rough;
	SPECULAR = stuff == 12 ? 0.8 : 0.35;
}
