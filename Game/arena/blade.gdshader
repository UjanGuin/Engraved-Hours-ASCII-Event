shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform int style;
uniform float rank;
uniform float fade;
uniform float blessing;
uniform float charge;
varying float along;
varying float facet;
varying float bevel;

void vertex(){
	along = clamp((VERTEX.y - .2)/1.63, 0., 1.);
	facet = NORMAL.x;
	bevel = abs(VERTEX.x) / .134;
	if (style == 1) VERTEX.x *= 1.22;
	if (style == 2) VERTEX.x *= .74;
	if (style == 3) VERTEX.x += .09*sin(along*3.14159);
	if (style == 5) VERTEX.x *= 1.45;
}

void fragment(){
	vec3 shade;
	if (style == 4) {
		// Keep a bright ridge down to the point, framed by red-hot edges.
		float ridge = 1. - smoothstep(.15,.56,bevel);
		float heat = .5 + .5*sin(along*16. - TIME*4.);
		shade = mix(vec3(.98,.18+.13*heat,.02),vec3(1.,.85,.48),ridge);
		shade.g += .1*facet;
	} else if (style == 5) {
		// A single reflection passes from guard to tip, then rests.
		float sweep = fract(TIME / 3.6)*2.4 - .32;
		float shine = 1. - smoothstep(.015,.17,abs(along - sweep));
		shade = tint.rgb*(.77 + .35*facet + .09*along);
		shade = mix(shade,vec3(1.,.94,.62),shine*.66);
	} else {
		float wave = pow(.5 + .5*cos(13.*along - TIME*5.), 4.);
		shade = tint.rgb * (.68 + .31*facet + .17*wave*rank);
		shade += mix(tint.rgb,vec3(1.),.58) * (.19*along + .24*wave);
	}
	if (blessing > 0.) {
		float flow = pow(.5 + .5*cos(along*24. - TIME*5.), 5.);
		float edge = smoothstep(.32,.83,bevel);
		float filled = smoothstep(along-.075,along+.075,blessing*1.18-.08);
		float front = 1.-smoothstep(.0,.105,abs(along-blessing*1.18+.08));
		float gold = (.22 + .43*edge + .33*flow)*filled;
		shade += vec3(1.,.84,.46)*front;
		shade = mix(shade,vec3(1.,.72,.21),gold);
		shade += vec3(.24,.17,.07)*flow*charge;
	}
	ALBEDO = mix(shade,vec3(.015),fade);
}
