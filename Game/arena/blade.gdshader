shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform int style;
uniform float rank;
uniform float fade;
varying float along;
varying float facet;

void vertex(){
	along = clamp((VERTEX.y - .2)/1.63, 0., 1.);
	facet = NORMAL.x;
	if (style == 1) VERTEX.x *= 1.22;
	if (style == 2) VERTEX.x *= .74;
	if (style == 3) VERTEX.x += .09*sin(along*3.14159);
	if (style == 5) VERTEX.x *= 1.45;
}

void fragment(){
	float wave = pow(.5 + .5*cos(13.*along - TIME*5.), 4.);
	vec3 shade = tint.rgb * (.68 + .31*facet + .17*wave*rank);
	shade += mix(tint.rgb,vec3(1.),.58) * (.19*along + .24*wave);
	ALBEDO = mix(shade,vec3(.015),fade);
}
