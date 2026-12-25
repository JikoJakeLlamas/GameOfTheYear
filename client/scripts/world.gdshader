shader_type spatial;
// Buildings and things made in Blender (tools/blender). They all share one painted picture.
// Vertex color: rgb is the shade between things, worked out beforehand. a is what the player can paint:
// 0.75 the roof, 0.5 the walls, 0.25 windows and lamps.

uniform sampler2D atlas : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 roof : source_color = vec3(0.29, 0.43, 0.61);
uniform vec3 walls : source_color = vec3(0.96, 0.91, 0.78);
global uniform float night;
varying flat int part;

void vertex() {
	part = int(COLOR.a * 4.0 + 0.5);
}

void fragment() {
	vec3 color = texture(atlas, UV).rgb;
	float shine = 0.0;
	if (part == 3) {
		// The lit rims of the tiles keep a little of their own white.
		float light = dot(color, vec3(0.333));
		color = mix(roof * light * 1.9, vec3(light), 0.1 + 0.12 * smoothstep(0.55, 0.9, light));
	} else if (part == 2) {
		color *= walls * 1.12;
	} else if (part == 1) {
		shine = smoothstep(0.3, 0.55, color.r - color.b); // the glass, not its frame
	}
	vec3 shade = mix(vec3(1.0), COLOR.rgb, 0.82);
	if (part == 4) {
		// Wood and red boards take more sun than grey stone, which only gets warmer.
		float tint = smoothstep(0.03, 0.2, max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b)));
		color = min(color * mix(vec3(0.98, 0.93, 0.85), vec3(1.24, 1.2, 1.14), tint), vec3(1.0));
	}
	ALBEDO = color * mix(shade, vec3(1.0), shine) * (1.0 - 0.45 * shine);
	EMISSION = color * shine * (0.62 + 0.55 * night);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
