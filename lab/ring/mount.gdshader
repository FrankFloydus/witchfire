shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float heat = 0.;
vec4 jewel(vec4 c) {
	float key = max(0., c.g-max(c.r,c.b));
	float a = c.a * (1.-smoothstep(.06,.68,key));
	vec3 rgb = vec3(c.r, c.g-key,c.b);
	return vec4(rgb*a,a);
}
void fragment() {
	vec2 tap = TEXTURE_PIXEL_SIZE * 1.32;
	vec4 ring = vec4(0.);
	for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){
		ring += jewel(textureLod(TEXTURE, UV + vec2(float(x),float(y))*tap,0.0))/9.;
	}
	float shadow = 0.;
	for(int i=-2; i<=2; i++) shadow += jewel(textureLod(TEXTURE, UV + vec2(float(i)*.008,-.021),0.0)).a*.10;
	vec3 reflection = vec3(.12,.71,.46)*heat*ring.a*(.035+.31*ring.g);
	float rim = 0.;
	for(int j=0;j<8;j++){
		float a = float(j)*.785398;
		rim = max(rim, jewel(textureLod(TEXTURE,UV+vec2(cos(a),sin(a))*.017,0.0)).a);
	}
	vec3 dressed = max(ring.rgb * 1.12 - vec3(.145)*ring.a, vec3(0.));
	COLOR = vec4(dressed*vec3(.97,.89,.97) + reflection, ring.a+max(rim*.80,shadow)*(1.-ring.a));
}
