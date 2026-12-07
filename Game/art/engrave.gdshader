shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float cell = 4.0;
uniform float enabled = 1.0;
uniform vec2 canvas_size = vec2(1440.,900.);
float lightness(vec3 c){return dot(c, vec3(.29,.56,.15));}
void fragment(){
 vec2 grid = canvas_size / vec2(cell*.72,cell);
 vec2 g = UV * grid;
 vec2 uv = (floor(g)+.5)/grid;
 vec3 src = texture(TEXTURE,uv).rgb;
 float l = lightness(src);
 float dx = lightness(texture(TEXTURE, uv + vec2(1./grid.x,0.)).rgb)-l;
 float dy = lightness(texture(TEXTURE, uv + vec2(0.,1./grid.y)).rgb)-l;
 float noise = fract(sin(dot(floor(g),vec2(12.9898,78.233)))*43758.5453);
 float id = clamp(floor(l*19.+noise*1.8),0.,14.);
 if (length(vec2(dx,dy))>.085) {id = abs(dx)>abs(dy)*1.8 ? 15. : (abs(dy)>abs(dx)*1.8 ? 16. : (dx*dy>0. ? 17. : 18.));}
 vec2 q = fract(g);
 float ink = texture(atlas,vec2((id+q.x)/19.,q.y)).r;
 vec3 paper = vec3(.027,.036,.042);
 vec3 pigment = min(vec3(1.),src*1.48+vec3(.12,.105,.095));
 float edge=clamp(length(vec2(dx,dy))*1.8,0.,.8);
 vec3 engraving = paper + src*.22 + pigment*ink*(1.00+edge);
 COLOR=vec4(mix(src,engraving,enabled),1.);
}