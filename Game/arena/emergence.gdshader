shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float rise;
varying flat float flake;
varying float opacity;

void vertex() {
	// One floor quad and a spray of small billboards. Both use scene depth
	// before the ink pass converts their silhouettes to ASCII.
	float id = float(INSTANCE_ID);
	flake = min(id, 1.);
	if (INSTANCE_ID == 0) {
		VERTEX = vec3(VERTEX.x, .008, VERTEX.y) * 2.8;
		opacity = smoothstep(0., .12, rise) * (1. - smoothstep(.58, 1., rise));
	} else {
		// Dirt is displaced at the lip by the wrists, then by the push off.
		bool late = id > 46.;
		float launch = (late ? .53 : .19) + .16 * fract(id * .618);
		float t = clamp((rise-launch) / (late ? .30 : .39), 0., 1.);
		float radius = .23 + (.38 + .68*fract(id * .73)) * t;
		vec3 point = vec3(cos(id * 2.4) * radius,
			(1.15 + 1.7 * fract(id * .137)) * t * (1. - t), sin(id * 2.4) * radius);
		if (late) point += vec3(mod(id, 2.) < 1. ? -.42 : .42, 0., -.32);
		vec4 position = MODELVIEW_MATRIX * vec4(point, 1.);
		MODELVIEW_MATRIX = mat4(1.);
		MODELVIEW_MATRIX[3] = position;
		VERTEX *= .052 + .059 * fract(id * .57);
		opacity = 4. * t * (1. - t);
	}
}

void fragment() {
	if (flake > .5) {
		ALBEDO = vec3(.22, .11, .14);
		ALPHA = opacity;
	} else {
		vec2 p = UV * 2. - 1.;
		float r = length(p);
		float sector = atan(p.y, p.x + .00001) * (12. / TAU);
		float bend = .28 * abs(fract(3. * r + .13) - .5) + .085 * sin(17. * r);
		float ray = sector + bend;
		float reach = (.73 + .24 * fract(floor(ray) * .618)) * smoothstep(0., .28, rise);
		float edge = abs(fract(ray) - .5) * r;
		float width = .12 - .08 * r;
		float core = 1. - smoothstep(width * .23, width * .58, edge);
		ALBEDO = mix(vec3(.012, .006, .01), vec3(.92, .055, .09), core);
		ALPHA = opacity * (1. - smoothstep(width * .7, width, edge))
			* (1. - smoothstep(reach - .12, reach, r));
	}
}
