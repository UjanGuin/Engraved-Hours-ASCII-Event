shader_type spatial;
render_mode unshaded;
varying vec2 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 row=pos*vec2(.77,1.54);
	row.x+=.5*mod(floor(row.y),2.);
	vec2 mortar=min(fract(row),1.-fract(row));
	float edge=1.-smoothstep(.012,.045,min(mortar.x,mortar.y));
	vec2 tile=floor(row);
	float grain=fract(sin(dot(tile,vec2(17.23,48.61)))*4218.);
	float joints=step(.91,grain)*step(.92,fract(row.x))*step(.58,fract(row.y));
	ALBEDO=vec3(.72,.83,1.)*(.085+grain*.044+edge*.095+joints*.12);
}