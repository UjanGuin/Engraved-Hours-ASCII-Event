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
	if(outfit==1){
		VERTEX.xz*=1.+.09*UV.y;
		VERTEX.y+=hem*(.10+.10*abs(sin(UV.x*15.708)));
	}else if(outfit==2){
		VERTEX.y+=hem*(.07+.18*cos(UV.x*3.14159));
	}else if(outfit==3){
		VERTEX.y+=hem*(.32-.14*cos((UV.x-.5)*5.36)+.08*cos(UV.x*50.265));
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
		cloth=mix(vec3(.22,.043,.063),vec3(.72,.17,.16),fold);
		trim=vec3(.97,.69,.30);
		seam=max(seam,max(1.-smoothstep(.012,.024,edge),1.-smoothstep(.008,.015,abs(UV.y-.86))));
	}else if(outfit==2){
		cloth=mix(vec3(.44,.24,.105),vec3(.94,.78,.48),fold);
		trim=vec3(.07,.41,.45);
		float zigzag=abs(fract(UV.x*14.)-.5);
		seam=max(seam,1.-smoothstep(.018,.028,abs(UV.y-.79-.19*zigzag)));
	}else if(outfit==3){
		cloth=mix(vec3(.038,.15,.14),vec3(.21,.49,.32),fold);
		trim=vec3(.63,.78,.42);
		seam=max(seam,1.-smoothstep(.006,.018,edge));
	}
	ALBEDO=mix(mix(cloth,trim,seam),vec3(.022),fade);
	ROUGHNESS=.93;
}
