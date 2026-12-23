shader_type spatial;
// Falling drops around the camera. Each drop's place comes from INSTANCE_CUSTOM and wraps around,
// so the rain stays put in the world while the camera moves.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

const vec3 AREA = vec3(34.0, 14.0, 26.0);
uniform float strength = 0.0;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 at = INSTANCE_CUSTOM.xyz * AREA;
	at.y -= TIME * (15.0 + 5.0 * INSTANCE_CUSTOM.w);
	at.x += at.y * 0.12;
	at.xz -= middle.xz;
	at = mod(at, AREA) - vec3(AREA.x * 0.5, 0.0, AREA.z * 0.5);
	VERTEX.x += VERTEX.y * 0.12;
	VERTEX += at;
}

void fragment() {
	ALBEDO = vec3(0.78, 0.87, 0.97);
	ALPHA = 0.42 * strength;
}
