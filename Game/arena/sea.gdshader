shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 shore;
uniform float clock;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float swell(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.,0.)), f.x),
	           mix(hash(cell + vec2(0.,1.)), hash(cell + 1.), f.x), f.y);
}

void fragment() {
	vec2 p = point;
	float t = clock * .38;
	// Broad opposing currents bend the smaller, wind-driven ripples.
	float current = swell(p * .052 + vec2(t * .13, -t * .22));
	vec2 wind = mat2(vec2(.84,.54),vec2(-.54,.84)) * p;
	wind.y += current * 5. + sin(wind.x * .19 - t) * .75;
	float a = swell(wind * vec2(.21,1.18) + vec2(t,-t));
	float b = swell(wind * vec2(.43,2.4) - vec2(t*.53,-t*.7));
	float light = .62 * a + .38 * b;
	vec3 water = mix(vec3(.025,.073,.142),vec3(.066,.25,.37),current);
	water *= .72 + light * .62;
	water += vec3(.19,.32,.43) * smoothstep(.68,.92,light);
	vec2 edge = vec2(abs(p.x),-p.y) - shore;
	float distance_out = length(max(edge,vec2(0.)));
	float foam = 1. - smoothstep(2.1, 4. + 2.4 * a, distance_out);
	water += vec3(.15,.30,.32) * foam * smoothstep(.22,.69,b);
	// Lanterns on the sea wall leave broken amber reflections.
	float along = edge.x > edge.y ? p.y + shore.y : p.x + shore.x;
	float lamp = abs(mod(along + 4. + (b - .5) * 3., 16.) - 8.);
	water += vec3(.58,.29,.085) * exp(-lamp * .91 - distance_out * .12) * smoothstep(.14,.7,light);
	ALBEDO = water;
}
