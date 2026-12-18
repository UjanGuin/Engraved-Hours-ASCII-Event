shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float clock;
varying float strength;
varying float hue;

void vertex() {
	float id = VERTEX.x;
	float seed = fract(id * .754878);
	float speed = .65 + .55 * fract(id * .382);
	float age = fract(clock * speed + seed);
	float progress = age - (1. - UV.x) * (.08 + .16 * seed);
	float angle = id * 2.39996 + .58 * progress + .21 * sin(id + clock * 1.7);
	float radius = .29 + (.78 + .8 * seed) * progress;
	float height = .45 + fract(id * .41421) * 1.25 + .37 * progress
		+ .12 * sin(6. * progress + id);
	VERTEX = vec3(cos(angle) * radius, height, sin(angle) * radius);
	VERTEX.y += (UV.y - .5) * (.04 + .093 * UV.x);
	strength = smoothstep(.0, .22, age) * (1. - smoothstep(.48, 1., age));
	hue = fract(id * .291);
}

void fragment() {
	float core = 1. - abs(UV.y * 2. - 1.);
	ALBEDO = mix(vec3(.65,.075,.76), vec3(1.,.12,.18), hue);
	ALPHA = strength * sqrt(max(core,0.)) * smoothstep(.0,.60,UV.x) * (1. - smoothstep(.84,1.,UV.x));
}
