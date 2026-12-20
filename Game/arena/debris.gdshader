shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float age;
uniform float duration;

void vertex() {
	float t = min(1., age / max(INSTANCE_CUSTOM.w,.01));
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 centre = base + (1.-t)*INSTANCE_CUSTOM.xyz;
	centre.y += 11.*INSTANCE_CUSTOM.w*INSTANCE_CUSTOM.w*t*(1.-t);
	MODELVIEW_MATRIX = mat4(1.);
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * vec4(centre,1.);
}

void fragment() {
	float start = .68*(1.-COLOR.a);
	float fade = smoothstep(start,start+.32,(age-.56)/duration);
	ALBEDO = COLOR.rgb;
	ALPHA = (1.-fade) * mix(.93,.65,smoothstep(.2,.56,age));
}
