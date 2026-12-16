shader_type canvas_item;
render_mode unshaded;

uniform float elapsed;
uniform float rise;
uniform float fade;

void fragment() {
	// Soft, divergent shafts converge above the player. Keep the frame opaque
	// for the checkpoint switch, then narrow the beam around the returning hero.
	float x = (UV.x - 0.5) * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float y = UV.y;
	float angle = x / (y + 0.38);
	float band = 0.5 + 0.5 * sin(31.0 * angle + elapsed + sin(13.0 * angle - elapsed));
	float fine = 0.5 + 0.5 * cos(95.0 * angle - 1.3 * elapsed);
	float rays = band * band * (0.72 + 0.28 * fine);
	float cone = exp(-angle * angle * 9.0) * (1.0 - y * 0.54);
	float beam = exp(-abs(x) * 14.0);
	float glow = cone * (0.48 + 0.62 * rays) + 0.65 * beam;
	float veil = smoothstep(0.43, 0.98, rise) * (1.0 - smoothstep(0.02, 0.82, fade));
	vec3 amber = vec3(1.0, 0.69, 0.29);
	vec3 ivory = vec3(1.0, 0.965, 0.84);
	vec3 tint = mix(amber, ivory, clamp(0.6 * veil + glow, 0.0, 1.0));
	COLOR = vec4(tint, mix(veil, 1.0, min(1.0, glow * rise) * (1.0 - fade)));
}
