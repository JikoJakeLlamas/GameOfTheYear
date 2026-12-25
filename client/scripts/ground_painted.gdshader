shader_type spatial;
// Painted ground. Vertex color: r is the patch of grass, g is grass (1) or path (0), b is flat stones on the path, and a is 0 for bricks.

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
	grass = mix(vec3(dot(grass, vec3(0.3, 0.6, 0.1))), grass, 0.9) * vec3(1.08, 1.05, 0.9);
	vec3 way = texture(sand_paint, spot * 0.27).rgb * (0.9 + 0.22 * middle);
	vec3 stones = texture(stone_paint, spot * 0.3).rgb;
	way = mix(way, stones, smoothstep(0.4, 0.6, COLOR.b + (fine - 0.5) * 0.35 + (middle - 0.5) * 0.3));
	// Bricks, every other row half a brick further.
	vec2 at = spot * vec2(2.0, 4.0);
	at.x += 0.5 * mod(floor(at.y), 2.0);
	vec2 inside = abs(fract(at) - 0.5);
	vec2 soft = fwidth(at) + 0.03;
	float brick = (1.0 - smoothstep(0.455 - soft.x * 0.5, 0.455 + soft.x * 0.5, inside.x)) * (1.0 - smoothstep(0.42 - soft.y * 0.5, 0.42 + soft.y * 0.5, inside.y));
	float own = fract(sin(dot(floor(at), vec2(12.99, 78.23))) * 43758.5);
	vec3 laid = mix(vec3(0.56, 0.27, 0.19), vec3(0.74, 0.41, 0.27), own) * (0.82 + 0.34 * fine);
	way = mix(way, mix(vec3(0.72, 0.63, 0.51), laid, brick), smoothstep(0.4, 0.6, 1.0 - COLOR.a + (fine - 0.5) * 0.2));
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
