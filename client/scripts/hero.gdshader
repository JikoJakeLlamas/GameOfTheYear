shader_type spatial;
// An adventurer: the picture has the skin marked in its alpha channel, so one picture serves every skin color.
// In the picture of a hairstyle the alpha channel marks the hair, and leaves out ribbons.

uniform sampler2D picture : repeat_disable, filter_linear_mipmap;
uniform vec3 tone = vec3(1.0); // times the painted skin
uniform bool dyed = false;
uniform vec3 dye; // of the hair
uniform float bright = 0.1; // how light the painted hair is
uniform bool hair = false;
uniform bool tinted_eyes = false;
uniform vec3 iris;
uniform bool scarf = false;
uniform vec3 accent;
uniform float open = 1.0; // the eyes
uniform mat3 face; // from a place on the face to its place in the picture
uniform vec4 lids; // lower and upper edge of the eyes, and how wide
uniform bool bends = false; // the light copies for far away: bent here, not by the engine
uniform vec4 bones[39]; // three rows for each bone
varying vec2 spot; // where on the face, before any shape or move

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	spot = UV2;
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
}

const bool BLINKS = false; // the places on the face do not match the picture yet

void fragment() {
	vec2 at = UV;
	bool eyes = !hair && COLOR.r > 0.99 && spot.y > lids.x && spot.y < lids.y && abs(spot.x) < lids.z;
	if (BLINKS && eyes && open < 0.99) {
		// Closing the eyes squeezes them onto the lower lid, and the skin above follows.
		float up = min(lids.x + (spot.y - lids.x) / max(open, 0.05), lids.w);
		at = (face * vec3(spot.x, up, 1.0)).xy;
	}
	vec4 paint = eyes ? textureLod(picture, at, 0.0) : texture(picture, at);
	vec3 color = paint.rgb;
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	float glow = 0.0;
	ROUGHNESS = 0.85;
	if (hair) {
		if (dyed) {
			color = mix(color, dye * min(light / bright, 3.0), paint.a);
		}
		ROUGHNESS = 0.6;
	} else {
		color *= mix(vec3(1.0), tone, paint.a);
		glow = paint.a * 0.07;
		if (eyes) {
			float amber = smoothstep(0.4, 0.7, (color.r - color.b) / max(color.r, 0.001)) * (1.0 - paint.a);
			if (tinted_eyes) {
				color = mix(color, iris * (0.35 + 1.15 * light), amber);
			}
			glow = max(glow, (1.0 - paint.a) * 0.12);
		}
		if (scarf && COLOR.g > 0.99) {
			float red = smoothstep(0.45, 0.7, (color.r - max(color.g, color.b)) / max(color.r, 0.001)) * (1.0 - paint.a);
			color = mix(color, accent * min(color.r * 1.45, 1.3), red);
		}
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	color *= 1.0 + 0.2 * rim;
	ALBEDO = OUTPUT_IS_SRGB ? color : to_linear(color);
	EMISSION = ALBEDO * glow;
	SPECULAR = 0.35;
}
