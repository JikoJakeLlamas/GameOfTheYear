shader_type spatial;
// Grass and sandy paths. Vertex color: r is the patch of grass, g is grass (1) or path (0).

uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform vec3 dark_grass : source_color = vec3(0.33, 0.52, 0.17);
uniform vec3 light_grass : source_color = vec3(0.5, 0.66, 0.24);
uniform vec3 dry_grass : source_color = vec3(0.63, 0.68, 0.3);
uniform vec3 light_sand : source_color = vec3(0.87, 0.74, 0.54);
uniform vec3 dark_sand : source_color = vec3(0.72, 0.57, 0.38);
varying vec2 spot;

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	float wide = texture(surface, spot * 0.09).a;
	float middle = texture(surface, spot * 0.42 + 0.3).a;
	float fine = texture(surface, spot * vec2(2.6, 1.1)).a;
	vec3 grass = mix(dark_grass, light_grass, clamp(COLOR.r * 0.7 + (wide - 0.5) * 0.9 + 0.12, 0.0, 1.0));
	grass = mix(grass, dry_grass, smoothstep(0.62, 0.8, middle) * 0.35);
	float blades = texture(surface, spot * 0.135).g;
	grass *= 0.55 + 1.05 * blades + 0.1 * (fine - 0.5);
	grass = mix(grass, light_grass * 1.25, smoothstep(0.6, 0.8, blades) * 0.45);
	vec3 sand = mix(dark_sand, light_sand, 0.25 + 0.75 * middle) * (0.92 + 0.16 * fine);
	sand = mix(sand, vec3(0.62, 0.58, 0.52), smoothstep(0.71, 0.76, texture(surface, spot * 1.3 + 0.7).a) * 0.55); // pebbles
	float edge = COLOR.g + (middle - 0.5) * 0.45 + (fine - 0.5) * 0.35;
	float green = smoothstep(0.42, 0.56, edge);
	vec3 color = mix(sand, grass, green);
	color *= 1.0 - 0.2 * smoothstep(0.3, 0.46, edge) * (1.0 - smoothstep(0.5, 0.75, edge)); // the grass stands a little higher
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
