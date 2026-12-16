shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;
varying float shade;
uniform vec2 feet;
uniform float clock;
void vertex(){
	float phase = INSTANCE_CUSTOM.r * 6.28318;
	float swell = sin(clock * 1.85 + phase + UV2.x * .5 - UV.y * 1.9);
	float ripple = sin(clock * 3.05 + UV2.x + phase - UV.y * 3.6);
	float gust = .42 + .29 * sin(clock * 1.37);
	VERTEX.xz += vec2(.15, .067) * (gust + .69 * swell + .3 * ripple) * UV.y * UV.y;
	vec2 away = VERTEX.xz - feet;
	float distance_to_feet = length(away);
	float bend = (1. - smoothstep(.12,.84,distance_to_feet)) * UV.y * UV.y;
	VERTEX.xz += .41 * bend * away / max(.08, distance_to_feet);
	VERTEX.y -= .37 * bend;
	shade = UV.x * (.74 + INSTANCE_CUSTOM.g * .4) * (.23 + .77 * UV2.y);
}
void fragment(){
	ALBEDO = mix(vec3(.025,.095,.067), vec3(.30,.68,.29), shade);
}
