shader_type spatial;
// Painted ground. Vertex color: r is the patch of grass, g is grass (1) or path (0), b is flat stones on the path.

uniform sampler2D grass_paint : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sand_paint : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_paint : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
varying vec2 spot;

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	float wide = texture(surface, spot * 0.05).a;
	float middle = texture(surface, spot * 0.31 + 0.3).a;
	float fine = texture(surface, spot * vec2(2.6, 1.1)).a;
	vec3 grass = texture(grass_paint, spot * 0.29).rgb;
	float patches = clamp(COLOR.r * 0.75 + (wide - 0.5) * 1.3 + 0.1, 0.0, 1.0);
	grass *= mix(vec3(0.76, 0.84, 0.74), vec3(1.1, 1.03, 0.92), patches);
	grass = mix(grass, grass * vec3(1.28, 1.08, 0.72), smoothstep(0.55, 0.78, middle) * 0.55); // drier
	grass = mix(vec3(dot(grass, vec3(0.3, 0.6, 0.1))), grass, 0.9) * vec3(1.14, 1.1, 1.05);
	vec3 way = texture(sand_paint, spot * 0.27).rgb * (0.9 + 0.22 * middle);
	vec3 stones = texture(stone_paint, spot * 0.3).rgb;
	way = mix(way, stones, smoothstep(0.4, 0.6, COLOR.b + (fine - 0.5) * 0.35 + (middle - 0.5) * 0.3));
	float edge = COLOR.g + (middle - 0.5) * 0.4 + (fine - 0.5) * 0.45;
	float green = smoothstep(0.44, 0.54, edge);
	vec3 color = mix(way, grass, green);
	// The grass stands a little higher: a dark rim on the path, a light one on the grass.
	color *= 1.0 - 0.38 * smoothstep(0.26, 0.45, edge) * (1.0 - smoothstep(0.46, 0.56, edge));
	color *= 1.0 + 0.16 * smoothstep(0.5, 0.58, edge) * (1.0 - smoothstep(0.6, 0.78, edge));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
