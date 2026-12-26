shader_type spatial;
// An adventurer. A mask beside the picture marks the skin (red) and the hair (green), so one picture serves every color.

uniform sampler2D picture : repeat_disable, filter_linear_mipmap;
uniform sampler2D mask : repeat_disable, filter_linear_mipmap;
uniform vec3 tone = vec3(1.0); // times the painted skin
uniform bool dyed = false;
uniform vec3 dye; // of the hair
uniform float bright = 0.1; // how light the painted hair is
uniform bool hair = false; // a hairstyle, without a face
uniform bool tinted_eyes = false;
uniform vec3 iris;
uniform bool scarf = false;
uniform vec3 accent;
uniform float open = 1.0; // the eyes
uniform vec4 lids; // lower and upper edge of the eyes, where the middle of an eye is, and half its width
uniform vec3 lid; // the painted skin around them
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

void fragment() {
	vec3 color = texture(picture, UV).rgb;
	vec2 which = texture(mask, UV).rg;
	which = clamp(which, 2.0 * COLOR.ab - 1.0, 2.0 * COLOR.ab); // from afar the mask mixes with what lies beside it
	float light = dot(color, vec3(0.3, 0.59, 0.11));
	ROUGHNESS = mix(0.9, 0.7, which.g);
	SPECULAR = 0.25;
	if (dyed) {
		color = mix(color, dye * min(light / bright, 3.0), which.g);
	}
	if (!hair) {
		color *= mix(vec3(1.0), tone, which.r);
		if (COLOR.r > 0.99 && spot.y > lids.x && spot.y < lids.y) {
			float side = (abs(spot.x) - lids.z) / lids.w; // -1 to 1 over an eye
			float eye = (1.0 - which.r) * (1.0 - which.g) * step(abs(side), 1.25);
			if (tinted_eyes) {
				float amber = smoothstep(0.4, 0.7, (color.r - color.b) / max(color.r, 0.001));
				color = mix(color, iris * (0.35 + 1.15 * light), amber * eye);
			}
			if (open < 0.99) {
				float edge = mix(lids.x + (lids.y - lids.x) * (0.12 + 0.13 * side * side), lids.y, open);
				color = mix(color, lid * tone, eye * smoothstep(-0.0005, 0.0005, spot.y - edge));
				if (open < 0.4) {
					color = mix(color, lid * tone, eye); // the white below too
				}
				float lash = smoothstep(0.0022, 0.0012, abs(spot.y - edge)) * smoothstep(1.0, 0.9, abs(side));
				color = mix(color, vec3(0.2, 0.1, 0.07), lash * (1.0 - which.g));
			}
		}
		if (scarf && COLOR.g > 0.99) {
			float red = smoothstep(0.45, 0.7, (color.r - max(color.g, color.b)) / max(color.r, 0.001)) * (1.0 - which.r);
			color = mix(color, accent * min(color.r * 1.45, 1.3), red);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : to_linear(color);
}

// Soft light that reaches around, and shadows that are never quite dark: a face stays friendly at any time of the day.
void light() {
	float around = clamp((dot(NORMAL, LIGHT) + 0.6) / 1.6, 0.0, 1.0);
	float shade = LIGHT_IS_DIRECTIONAL ? mix(0.55, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += around * shade * LIGHT_COLOR / PI;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 24.0);
	SPECULAR_LIGHT += shine * shade * 0.04 * LIGHT_COLOR / PI;
}
