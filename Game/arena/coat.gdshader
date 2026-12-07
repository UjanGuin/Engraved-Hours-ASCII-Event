shader_type spatial;
render_mode cull_disabled;
uniform float clock = 0.;
uniform vec2 drag = vec2(0.);
uniform float fade = 0.;
void vertex(){
	float hem=UV.y*UV.y;
	float wave=sin(UV.x*18.+clock*3.5-UV.y*4.);
	VERTEX.xz+=hem*(drag+vec2(.055*wave,.048*cos(UV.x*14.+clock*2.6)));
	VERTEX.y+=hem*(.09*wave+.36*length(drag));
}
void fragment(){
	float fold=.5+.5*cos(UV.x*64.+UV.y*1.7);
	vec3 cloth=mix(vec3(.28,.30,.30),vec3(.68,.67,.59),fold*.71);
	float seam=1.-smoothstep(.007,.017,abs(UV.y-.94));
	ALBEDO=mix(mix(cloth,vec3(.82,.78,.63),seam),vec3(.022),fade);
	ROUGHNESS=.93;
}
