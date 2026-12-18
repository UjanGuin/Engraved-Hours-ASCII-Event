shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec4 tint : source_color;
uniform int style;
uniform float rank;
uniform float fade;

void fragment(){
	float t = TIME;
	float y = 1. - UV.y;
	float x = (UV.x - .5)*2.;
	float amplitude = .76 + rank*.08;
	float core = .27 * (1.-smoothstep(.5,.97,y));
	float v = y*42. - t*9. + sign(x)*2.;
	float noise = sin(v + sin(y*14.-t*5.))*.5 + .5;
	float rim = .0;
	if (style == 1) {
		rim = .24*pow(noise,5.);
	} else if (style == 2) {
		rim = .14 + .14*sin(y*19.-t*4.);
	} else if (style == 3) {
		x -= .27*sin(3.14159*y);
		rim = .28*pow(.5+.5*sin(y*20.-t*3.+x*4.),2.);
	} else if (style == 4) {
		rim = (.32+.49*noise)*(.77+.23*sin(y*61.-t*14.));
	} else {
		rim = .24*abs(sin(y*24.-t*3.));
	}
	float line = core + rim * amplitude;
	float mask = smoothstep(.04,.13,y)*(1.-smoothstep(.77,1.,y));
	float glow = 1.-smoothstep(line*.64,line+.14,abs(x));
	ALBEDO = style == 4 ? mix(tint.rgb,vec3(1.,.65,.1),noise*.55) : tint.rgb;
	ALPHA = glow * mask * (.55+.08*rank) * (1.-fade);
}
