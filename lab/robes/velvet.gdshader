shader_type canvas_item;
render_mode unshaded;

// The two recesses share the same light and engraved arcs.
float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment() {
	vec2 dims = 1./SCREEN_PIXEL_SIZE;
	vec2 p = vec2(fract(UV.x*2.)-.5, UV.y-.49) * dims * vec2(.5,1.) / min(dims.y,dims.x*.60);
	float r = length(p);
	float a = atan(p.y,p.x);
	float hair = max(.001,1./min(dims.x*.6,dims.y));
	float rings = min(abs(r-.324),min(abs(r-.341),abs(r-.319)));
	float score = 1.-smoothstep(.0,hair,rings);
	float star = abs(fract(a*22.9183+.5)-.5);
	score += (1.-smoothstep(.006,.007,abs(r-.329)))*(1.-smoothstep(.01,.064,star));
	float speck = grain(floor(SCREEN_UV*dims/2.));
	vec3 c = mix(vec3(.032,.024,.044),vec3(.20,.149,.187),exp(-r*r*14.));
	c += (.35+speck)*.125*vec3(1.,.72,.38)*score;
	c += (speck-.5)*.021;
	c += .02*sin(11.*a+r*32.)*exp(-r*5.);
	COLOR = vec4(c,1.);
}
