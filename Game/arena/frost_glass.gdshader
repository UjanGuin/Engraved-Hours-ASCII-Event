shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

float noise_cell(vec2 grid) {
	return fract(sin(dot(grid, vec2(39.346, 11.135))) * 43758.5453);
}

float frost_noise(vec2 at) {
	vec2 base = floor(at);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(at));
	float top = mix(noise_cell(base), noise_cell(base + vec2(1.0, 0.0)), blend.x);
	float bottom = mix(noise_cell(base + vec2(0.0, 1.0)), noise_cell(base + vec2(1.0, 1.0)), blend.x);
	return mix(top, bottom, blend.y);
}

void fragment() {
	vec2 edge_distance = min(UV, 1.0 - UV) * vec2(1.08, 1.88);
	float frost = frost_noise(UV * vec2(14.0, 23.0));
	float edge = 1.0 - smoothstep(.015, .16 + frost * .07, min(edge_distance.x, edge_distance.y));
	float vein = 1.0 - smoothstep(.009, .028, abs(UV.x - UV.y * .37 - .29 + (frost - .5) * .08));
	float light = clamp(edge * .72 + frost * .25 + vein * .16, 0.0, 1.0);
	ALBEDO = mix(vec3(.39, .67, .84), vec3(.78, .94, 1.0), light);
	ALPHA = .38 + edge * .34 + frost * .16 + vein * .08;
}
