shader_type spatial;
render_mode unshaded;

varying vec2 paving;

void vertex() {
	paving = VERTEX.xz;
}

void fragment() {
	// Lay staggered flagstones across the doorway, with a stepped outer edge.
	vec2 grid = paving / vec2(1.42, .93);
	grid.x += .5 * mod(floor(grid.y), 2.);
	vec2 tile = floor(grid);
	float grain = fract(sin(dot(tile, vec2(21.73, 71.31))) * 3178.);
	float distance_out = length((paving - vec2(0., -6.)) * vec2(1.15, 1.));
	if (distance_out > 15. + 1.45 * grain) {
		discard;
	}
	vec2 edge = .5 - abs(fract(grid) - .5);
	float seam = smoothstep(.006, .035, min(edge.x, edge.y));
	vec3 stone = mix(vec3(.114, .102, .168), vec3(.213, .197, .287), grain);
	// The circular inlay projects as an ellipse and gives the floor depth.
	float radius = length(paving);
	float angle = atan(paving.y, paving.x);
	float petal = 2.04 + .72 * cos(8. * angle);
	float ring = min(abs(radius - 3.37), abs(radius - 3.08));
	float line = min(ring, min(abs(radius - petal), abs(radius - .94)));
	float gold = 1. - smoothstep(.02, .065, line);
	stone = mix(stone, vec3(.73, .395, .14), .78 * gold);
	float lamps = length(vec2(abs(paving.x) - 4.4, paving.y + 4.));
	stone += vec3(.27, .09, .02) * (1. - smoothstep(.0, 3.9, lamps));
	stone = mix(stone, vec3(.09, .095, .12), smoothstep(11., 16., distance_out));
	ALBEDO = stone * mix(.49, 1., seam);
}
