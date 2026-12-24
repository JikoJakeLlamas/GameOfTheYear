shader_type spatial;
// Butterflies by day and fireflies by night. INSTANCE_CUSTOM: own rhythm, wing color as a hue, 1 for a firefly.
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform float night;
global uniform float wind;
varying vec3 tint;
varying float glow;

void vertex() {
	float own = INSTANCE_CUSTOM.x * 40.0;
	bool firefly = INSTANCE_CUSTOM.z > 0.5;
	float awake = firefly ? night : (1.0 - night) * step(wind, 0.12); // butterflies hide from rain and wind
	float t = TIME * (firefly ? 0.35 : 0.6) + own;
	vec3 at = vec3(sin(t) * 1.7 + sin(t * 2.3) * 0.5, 0.75 + 0.35 * sin(t * 1.7) + 0.08 * sin(t * 7.0), cos(t * 0.8) * 1.5 + cos(t * 1.9) * 0.4);
	if (firefly) {
		VERTEX *= 0.45;
		glow = 0.35 + 0.65 * max(sin(t * 5.0), 0.0);
		tint = vec3(1.0, 0.95, 0.45);
	} else {
		float flap = sin(TIME * 13.0 + own) * 1.1;
		VERTEX = vec3(VERTEX.x * cos(flap), abs(VERTEX.x) * sin(flap), VERTEX.z);
		float turn = t * 0.9;
		VERTEX.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xz;
		tint = 0.74 + 0.26 * cos(6.283 * (INSTANCE_CUSTOM.y + vec3(0.0, 0.33, 0.67)));
		glow = 0.0;
	}
	VERTEX = VERTEX * awake + at;
}

void fragment() {
	ALBEDO = tint * COLOR.rgb + tint * glow;
}
