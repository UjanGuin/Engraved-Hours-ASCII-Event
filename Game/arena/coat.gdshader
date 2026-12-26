shader_type spatial;
render_mode cull_disabled;
uniform float clock = 0.;
uniform vec3 waist;
uniform vec3 hem_offset;
uniform float twist;
uniform float fade = 0.;
uniform int outfit = 0;
void vertex(){
	float hem=UV.y*UV.y;
	// Change the cut before wind and movement act on the hem.
	if(outfit!=0){
		float waist_fit=1.-smoothstep(.0,.29,abs(UV.y-.28));
		VERTEX.xz*=mix(vec2(.94,.93),vec2(.76,.79),UV.y)-.17*waist_fit;
	}
	if(outfit==1){
		VERTEX.y+=hem*(.065+.08*abs(sin(UV.x*15.708)));
	}else if(outfit==2){
		VERTEX.y+=hem*(.18+.16*cos(UV.x*3.14159));
	}else if(outfit==3){
		float centre=abs(UV.x-.5);
		VERTEX.x*=.94;
		VERTEX.y+=hem*(.08+.41*smoothstep(.13,.46,centre)+.34*(1.-smoothstep(.0,.115,centre)));
	}
	if(outfit==5){
		VERTEX.y+=hem*(.06+.38*abs(sin(UV.x*9.42478)));
	}
	float turn = twist * hem;
	VERTEX.xz = mat2(vec2(cos(turn),-sin(turn)),vec2(sin(turn),cos(turn))) * VERTEX.xz;
	vec2 outward = normalize(VERTEX.xz);
	float billow = sin(UV.x*14. + clock*3.1 - UV.y*4.4)
		+ .42*cos(UV.x*31. - clock*4.3 + UV.y*5.7);
	vec3 drift = mix(waist * (2.*UV.y), hem_offset, smoothstep(.35,1.,UV.y));
	float lift = max(0.,drift.y);
	// Keep the leading folds clear of the legs as the back streams out.
	float inward = min(0.,dot(drift.xz,outward));
	drift.xz -= outward * inward * .84;
	float flutter = (.023 + .053*length(hem_offset.xz)) * billow * hem;
	VERTEX.xz += drift.xz + outward * (flutter + .26*lift);
	VERTEX.y += lift*(1.+.32*sin(UV.x*13.)) + .41*dot(drift.xz,drift.xz) + flutter*.58;
}
void fragment(){
	float fold=.5+.5*cos(UV.x*64.+UV.y*1.7);
	vec3 cloth=mix(vec3(.28,.30,.30),vec3(.68,.67,.59),fold*.71);
	float seam=1.-smoothstep(.007,.017,abs(UV.y-.94));
	vec3 trim=vec3(.82,.78,.63);
	float edge=min(UV.x,1.-UV.x);
	if(outfit==1){
		cloth=mix(vec3(.095,.016,.036),vec3(.43,.063,.073),fold);
		trim=vec3(.97,.69,.30);
		seam=max(seam,max(1.-smoothstep(.012,.024,edge),1.-smoothstep(.008,.015,abs(UV.y-.86))));
	}else if(outfit==2){
		cloth=mix(vec3(.27,.115,.044),vec3(.77,.53,.26),fold);
		trim=vec3(.07,.41,.45);
		seam=max(seam,1.-smoothstep(.012,.025,abs(UV.y-.86)));
	}else if(outfit==3){
		cloth=mix(vec3(.012,.045,.05),vec3(.047,.225,.175),fold);
		trim=vec3(.68,.55,.31);
		float piping=min(edge,abs(abs(UV.x-.5)-.12));
		seam=max(seam,1.-smoothstep(.004,.011,piping));
	}
	if(outfit==5){
		cloth=mix(vec3(.055,.031,.104),vec3(.25,.16,.46),fold);
		trim=vec3(.7,.65,.99);
		seam=max(seam,1.-smoothstep(.006,.013,abs(UV.y-.89)));
	}
	ALBEDO=mix(mix(cloth,trim,seam),vec3(.022),fade);
	ROUGHNESS=.93;
}
