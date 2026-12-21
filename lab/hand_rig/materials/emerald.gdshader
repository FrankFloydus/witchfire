shader_type spatial;
render_mode unshaded, cull_back;
uniform float gleam : hint_range(0.,1.) = 0.43;
void fragment() {
	vec3 key = normalize(vec3(-.22,.5,.9));
	float k = smoothstep(.1,.76,dot(NORMAL,key));
	vec3 facet = COLOR.rgb*(.72+.35*k);
	float sheen = pow(max(0.,dot(NORMAL,normalize(vec3(-.43,.47,.77)))),32.);
	ALBEDO = facet + gleam*vec3(.8,1.,.94)*sheen*min(1.0,length(facet)*2.);
}
