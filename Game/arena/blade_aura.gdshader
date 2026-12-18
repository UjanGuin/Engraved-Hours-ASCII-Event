shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec4 tint : source_color;
uniform int style;
uniform float rank;
uniform float fade;

void vertex(){
	// Face the camera across the blade, keeping its actual length and depth.
	if (style == 4 || style == 5) {
		vec2 axis = MODELVIEW_MATRIX[1].xy;
		vec2 across = vec2(axis.y,-axis.x) / max(length(axis),.001);
		MODELVIEW_MATRIX[0] = vec4(across * (style == 4 ? 1.42 : 1.),0.,0.);
	}
}

void fragment(){
	float t = TIME;
	float y = 1. - UV.y;
	float x = (UV.x - .5)*2.;
	float amplitude = .76 + rank*.08;
	float mask = smoothstep(.04,.13,y)*(1.-smoothstep(.77,1.,y));
	float glow;
	ALBEDO = tint.rgb;
	if (style == 4) {
		// Sweep tapered tongues up the edges. Leave the metal and tip clear.
		float u = abs(x);
		float phase = y*29. - t*6. + sign(x)*1.8 + sin(y*13.-t*3.5);
		float curl = sin(phase - u*8. + .6*sin(phase*1.7));
		float taper = 1. - smoothstep(.55,.95,y);
		float reach = (.17 + .39*pow(.5+.5*curl,2.))*amplitude*taper;
		float d = u - .19*(1.-.55*y);
		float flame = (1.-smoothstep(reach*.56,reach+.035,d))*smoothstep(-.08,.05,d);
		// Small flecks break away and cool as they drift towards the tip.
		float row = y*2.7 - t*.83 + sign(x)*.34;
		float age = fract(.66*t + floor(row)*.38 + sign(x)*.22);
		float drift = .37 + .48*age + .06*sin(7.*row);
		float spark = 1.-smoothstep(.025,.09,length(vec2(u-drift,fract(row)-.5)));
		spark *= sin(3.14159*age);
		float hot = 1.-smoothstep(.03,.29,d);
		ALBEDO = mix(vec3(1.,.105,.015),vec3(1.,.40,.035),max(hot,spark));
		glow = max(flame,spark*amplitude);
	} else if (style == 5) {
		float along = (y*1.82 - .07)/1.63;
		float sweep = fract(t/3.6)*2.4 - .32;
		float shine = 1.-smoothstep(.0,.11,abs(along-sweep));
		float halo = 1.-smoothstep(.18,.84,abs(x));
		glow = halo * (.13 + shine*.4);
	} else {
		float core = .27 * (1.-smoothstep(.5,.97,y));
		float rim = .0;
		if (style == 1) {
			float v = y*42. - t*9. + sign(x)*2.;
			float noise = sin(v + sin(y*14.-t*5.))*.5 + .5;
			rim = .24*pow(noise,5.);
		} else if (style == 2) {
			rim = .14 + .14*sin(y*19.-t*4.);
		} else if (style == 3) {
			x -= .27*sin(3.14159*y);
			rim = .28*pow(.5+.5*sin(y*20.-t*3.+x*4.),2.);
		}
		float line = core + rim * amplitude;
		glow = (1.-smoothstep(line*.64,line+.14,abs(x))) * (.55+.08*rank);
	}
	ALPHA = glow * mask * (1.-fade);
}
