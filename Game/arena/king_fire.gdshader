shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock;
uniform float charge;
uniform float intensity;
void fragment(){
	if(UV2.x > .5){
		if(intensity <= .02) discard;
		vec2 cell = floor(UV * vec2(7.,14.));
		float phase = UV2.x;
		float frame = floor(clock * 11. + fract(phase)) / 11.;
		float rise = frame * 6. + phase;
		float x = cell.x - 3. + floor(.5 + sin(rise - cell.y*.53) * cell.y*.16);
		float root = abs(cell.x-3.) + .8*sin(phase + cell.x*3.);
		if(cell.y < 1. && root > 1.85) discard;
		if(cell.y < 2. && root > 3.1) discard;
		float tip = (9. + 2.*sin(rise + x*1.8) + sin(phase + x*4.) - abs(x)*1.55) * intensity;
		float heat = tip - cell.y;
		float ember = floor(fract(frame*.85+phase)*12.) + 2.;
		if(heat <= 0.){
			if(cell.y != ember || cell.x != floor(phase*.33 + sin(rise)*1.3) - 2.) discard;
			ALBEDO = vec3(1.,.57,.12) * intensity;
		}else{
			vec3 color = vec3(.82,.09,.018);
			if(heat > 1.4) color = vec3(1.,.30,.025);
			if(heat > 3.4) color = vec3(1.,.57,.055);
			if(heat > 6.4) color = vec3(1.,.85,.29);
			ALBEDO = color * (.77 + .23*intensity) * (.63 + .37*smoothstep(0.,2.,cell.y));
		}
	}else{
		vec2 p = (UV*2.-1.)*1.12;
		float r = length(p);
		float a = atan(p.y,p.x);
		vec2 coal = floor(p * 13.);
		float grain = fract(sin(dot(coal, vec2(47.13,15.79)))*4137.);
		float rim = .94 + .055*sin(a*5.) + .038*sin(a*11.+1.) + .07*(grain-.5);
		if(r > rim) discard;
		r /= rim;
		float edge = smoothstep(.865,.92,r);
		float vein = abs(sin(a*6.+sin(r*13.)*.43+sin(r*25.)*.19));
		float cracks = (1.-smoothstep(.02,.12,vein))*smoothstep(.04,.46,r);
		if(intensity <= 0.){
			float ring = 1.-smoothstep(.025,.085,abs(r-charge));
			float glow = max(edge,max(cracks*charge,ring));
			ALBEDO = mix(vec3(.27,.045,.018),vec3(1.,.53,.09),glow);
		}else{
			float coals = grain * (.64 + .36*sin(clock*5.0 + grain*18.));
			ALBEDO = intensity * mix(vec3(.24,.04,.014),vec3(1.,.42,.055),max(cracks,coals)) * (1.-.52*edge);
		}
	}
}
