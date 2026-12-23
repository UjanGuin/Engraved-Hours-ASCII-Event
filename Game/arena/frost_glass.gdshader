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

uniform vec4 tint : source_color = vec4(.55,.86,1.,1.);
uniform int style = -1;
uniform float damage;
uniform float half_width = .54;
uniform float arc_depth = 0.;
uniform bool rail = false;

// The glass and the two horizontal rails share one circular cross-section.
// arc_depth is the distance from the middle of the panel to its ends.
void vertex() {
	if (arc_depth > 0.) {
		float x = clamp(VERTEX.x / .54, -1., 1.) * half_width;
		float radius = (half_width * half_width + arc_depth * arc_depth) / (2. * arc_depth);
		VERTEX.z -= radius - sqrt(radius * radius - x * x);
	}
}

void fragment() {
	vec2 edge_distance = min(UV, 1.0 - UV) * vec2(half_width * 2., 1.88);
	float frost = frost_noise(UV * vec2(14.0, 23.0));
	float edge = 1.0 - smoothstep(.015, .16 + frost * .07, min(edge_distance.x, edge_distance.y));
	float vein = 1.0 - smoothstep(.009, .028, abs(UV.x - UV.y * .37 - .29 + (frost - .5) * .08));
	float light = clamp(edge * .72 + frost * .25 + vein * .16, 0.0, 1.0);
	ALBEDO = mix(vec3(.39, .67, .84), vec3(.78, .94, 1.0), light);
	vec2 d = UV - vec2(.46,.54);
	float crack = abs(sin(5.*atan(d.y,d.x) + frost*1.4));
	float split = (1.-smoothstep(.01,.08,crack)) * (1.-smoothstep(damage*.63,damage*.63+.04,length(d)));
	ALBEDO += vec3(split);
	ALPHA = .38 + edge * .34 + frost * .16 + vein * .08 + split;
	if (rail) {
		ALBEDO = vec3(.686, .89, .976);
		ALPHA = .88;
	}
	ALBEDO *= tint.rgb / vec3(.55,.86,1.);
	if (!rail && style >= 0) {
		float pattern = 0.;
		if (style == 0) pattern = pow(abs(sin(UV.x*28.)*sin(UV.y*34.)),14.);
		if (style == 1) pattern = 1.-smoothstep(.003,.018,abs(UV.y-fract(-TIME*.12)));
		if (style == 2) pattern = pow(abs(sin((UV.x+UV.y)*25.-TIME*2.)),22.);
		if (style == 3) { pattern = frost_noise(UV*18.+vec2(0.,TIME*.3)); ALBEDO *= .42; }
		if (style == 4) pattern = pow(abs(sin(UV.x*19.)),18.);
		if (style == 5) pattern = pow(abs(sin((UV.x+UV.y)*14.)*sin((UV.x-UV.y)*14.)),8.);
		ALBEDO += tint.rgb * pattern * .24;
	}
}
