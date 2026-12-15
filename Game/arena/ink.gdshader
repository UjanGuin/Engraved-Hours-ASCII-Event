shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform vec2 canvas_size = vec2(1440.,900.);
uniform float cell = 9.;
float lum(vec3 c){return dot(c,vec3(.31,.56,.13));}
float glyph(float index, vec2 within_cell){
	return texture(atlas,vec2((index+within_cell.x)/19.,within_cell.y)).r;
}
void fragment(){
	vec2 grid=canvas_size/vec2(cell*.66,cell);
	vec2 p=UV*grid;
	vec2 sample_uv=(floor(p)+.5)/grid;
	vec2 subpixel=vec2(.22/grid.x,.22/grid.y);
	vec3 c=(texture(TEXTURE,sample_uv+vec2(-subpixel.x,-subpixel.y)).rgb+
		texture(TEXTURE,sample_uv+vec2(subpixel.x,-subpixel.y)).rgb+
		texture(TEXTURE,sample_uv+vec2(-subpixel.x,subpixel.y)).rgb+
		texture(TEXTURE,sample_uv+vec2(subpixel.x,subpixel.y)).rgb)*.25;
	float value=lum(c);
	float dx=lum(texture(TEXTURE,sample_uv+vec2(.8/grid.x,0.)).rgb)-value;
	float dy=lum(texture(TEXTURE,sample_uv+vec2(0.,.8/grid.y)).rgb)-value;
	float tone=clamp(value*14.,0.,14.);
	float low=floor(tone);
	float high=min(low+1.,14.);
	float tone_mix=smoothstep(.08,.92,fract(tone));
	float tone_mark=mix(glyph(low,fract(p)),glyph(high,fract(p)),tone_mix);
	float edge_id=abs(dx)>abs(dy)*1.7?15.:(abs(dy)>abs(dx)*1.7?16.:(dx*dy>0.?17.:18.));
	float edge_mark=glyph(edge_id,fract(p));
	float edge_mix=smoothstep(.052,.105,length(vec2(dx,dy)));
	float mark=mix(tone_mark,edge_mark,edge_mix);
	vec3 ink=min(vec3(1.),pow(max(c,vec3(0.)),vec3(.84))*1.60+.045);
	COLOR=vec4(vec3(.006,.008,.011)+c*.025+ink*mark*smoothstep(.01,.10,value),1.);
}
