shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float progress;
uniform float clock;

float stroke(float distance_to_line, float width) {
	return 1. - smoothstep(width, width + .014, abs(distance_to_line));
}

void fragment() {
	// Door coordinates in world units. The seal shares the doors' depth
	// so a sword or person in front always occludes the light.
	vec2 p = (UV - .5) * vec2(6.9,4.36);
	float radius = length(p);
	float polar = atan(p.y, p.x + .0001);
	float spokes = cos(8. * polar);
	float ring = stroke(radius - 1.08, .023) + stroke(radius - 1.31, .012);
	float petals = stroke(radius - .74 - .24 * spokes,.022);
	float facets = stroke(radius - .74 + .24 * spokes,.016);
	float teeth = stroke(radius - 1.2, .041) * step(.72,cos(40. * polar));
	float bands = stroke(abs(p.y)-1.45,.028) + stroke(p.y,.021)*step(1.3,abs(p.x));
	float studs = stroke(abs(p.y)-1.45,.08) * stroke(fract(p.x * 2.)-.5,.065);
	float outline = min(1.,ring + petals + facets + teeth + bands + studs);
	float limit = .35 + progress * 3.92;
	float frontier = 1. - smoothstep(.02,.46,abs(radius-limit));
	float spread = 1. - smoothstep(limit,limit+.16,radius);
	float shimmer = .82 + .17 * cos(clock * 2. - radius * 4.);
	ALBEDO = mix(vec3(.27,.04,.057), vec3(1.,.68,.24)*shimmer, spread);
	ALBEDO += vec3(.35,.32,.22) * frontier;
	ALPHA = min(1., outline * (.53+.45*spread) + .16*frontier);
}
