shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform vec2 canvas_size = vec2(1440.,900.);
uniform float cell = 9.;
float lum(vec3 c){return dot(c,vec3(.31,.56,.13));}
void fragment(){
	vec2 grid=canvas_size/vec2(cell*.66,cell);
	vec2 p=UV*grid;
	vec2 sample_uv=(floor(p)+.5)/grid;
	vec3 c=texture(TEXTURE,sample_uv).rgb;
	float value=lum(c);
	float dx=lum(texture(TEXTURE,sample_uv+vec2(.8/grid.x,0.)).rgb)-value;
	float dy=lum(texture(TEXTURE,sample_uv+vec2(0.,.8/grid.y)).rgb)-value;
	float id=clamp(floor(value*17.),0.,14.);
	if(length(vec2(dx,dy))>.070) id=abs(dx)>abs(dy)*1.7?15.:(abs(dy)>abs(dx)*1.7?16.:(dx*dy>0.?17.:18.));
	float mark=texture(atlas,vec2((id+fract(p.x))/19.,fract(p.y))).r;
	vec3 ink=min(vec3(1.),pow(max(c,vec3(0.)),vec3(.84))*1.60+.045);
	COLOR=vec4(vec3(.006,.008,.011)+c*.025+ink*mark*smoothstep(.01,.10,value),1.);
}