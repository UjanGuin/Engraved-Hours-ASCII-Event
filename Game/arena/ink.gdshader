shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec2 canvas_size = vec2(1440.,900.);
uniform float cell = 9.;
uniform bool reunion = false;
uniform float encounter_detail = 0.;
uniform float dawn;
float lum(vec3 c){return dot(c,vec3(.31,.56,.13));}
float glyph(float index, vec2 cell_uv, float level, float inset, vec2 lift){
	float x=clamp(cell_uv.x,inset,1.-inset);
	float y=cell_uv.y+(index<2. ? lift.x : (index<4. ? lift.y : 0.));
	float mask=step(0.,y)*(1.-step(1.,y));
	return textureLod(atlas,vec2((index+x)/19.,y),level).r*mask;
}
void fragment(){
	// Use output pixels, independent of the resolution of the 3D render target.
	vec2 output_size=1./SCREEN_PIXEL_SIZE;
	vec2 pitch=max(vec2(3.,5.),round(vec2(cell*.66,cell)*output_size/canvas_size));
	vec2 grid=output_size/pitch;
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
	// Filter the glyph footprint explicitly. Implicit derivatives cross atlas cells.
	vec2 glyph_size=vec2(textureSize(atlas,0))/vec2(19.,1.);
	vec2 footprint=glyph_size/pitch;
	float level=clamp(log2(max(footprint.x,footprint.y))-.3,0.,2.);
	float inset=.5*exp2(ceil(level))/glyph_size.x;
	// A fixed offset per cell breaks up scanlines without adding animated noise.
	float pattern=fract(52.9829189*fract(dot(floor(p),vec2(.06711056,.00583715))));
	// The atlas leaves 15 rows above . , and 8 above : ; with 2 below both pairs.
	// Shift by whole output pixels within that padding so the marks stay intact.
	vec2 lift=round((pattern*vec2(17.,10.)-2.)*pitch.y/glyph_size.y)/pitch.y;
	vec2 cell_uv=fract(p);
	float tone_mark=mix(glyph(low,cell_uv,level,inset,lift),glyph(high,cell_uv,level,inset,lift),tone_mix);
	float edge_id=abs(dx)>abs(dy)*1.7?15.:(abs(dy)>abs(dx)*1.7?16.:(dx*dy>0.?17.:18.));
	float edge_mark=glyph(edge_id,cell_uv,level,inset,vec2(0.));
	float edge_mix=smoothstep(.052,.105,length(vec2(dx,dy)));
	float mark=mix(tone_mark,edge_mark,edge_mix);
	vec3 ink=min(vec3(1.),pow(max(c,vec3(0.)),vec3(.84))*1.60+.045);
	COLOR=vec4(vec3(.006,.008,.011)+c*.025+ink*mark*smoothstep(.01,.10,value),1.);
	if (dawn > 0.) {
		vec3 sunlight = vec3(1.,.68,.38)*(.12+.33*pow(1.-UV.y,2.)+.65*value);
		COLOR.rgb += dawn*(sunlight + mark*ink*.35);
	}
	// Keep small facial features legible between the letters during the reunion.
	if (reunion || encounter_detail > 0.) {
		vec3 detail = texture(TEXTURE, UV).rgb;
		float weight = reunion ? 1. : encounter_detail;
		COLOR.rgb += detail * (.31 * weight * smoothstep(.08, .38, lum(detail)));
	}
}
