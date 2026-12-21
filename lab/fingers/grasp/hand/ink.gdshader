shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Native 627 px cels, registered at the wrist. The skin is the unequipped base.
uniform vec4 points[23];
uniform vec3 radiance[23];
uniform vec3 tint = vec3(.525,.145,1.);
uniform float power : hint_range(0.,1.) = 0.;
uniform float clock = 0.;
uniform bool classic = false;
uniform bool left_hand = false;

float value(vec3 rgb) {
	return dot(rgb,vec3(.25,.65,.1));
}

void fragment() {
	vec2 f = fract(UV*2.);
	vec2 p = f*627.;
	vec2 texel = TEXTURE_PIXEL_SIZE;
	float level = max(0.,log2(max(length(dFdx(UV)/texel),length(dFdy(UV)/texel))));
	vec4 paint = textureLod(TEXTURE,UV,level);
	if (classic || level < .02) {
		int mip = int(floor(level+.5));
		ivec2 dims = textureSize(TEXTURE,mip);
		paint = texelFetch(TEXTURE,clamp(ivec2(UV*vec2(dims)),ivec2(0),dims-1),mip);
	}
	float a = smoothstep(.055,.91,paint.a);
	// The lower row starts 26 pixels higher within its cell.
	p.y += step(.5,UV.y)*26.;
	// Break up the cut edge of the torn sleeve, keeping the wrist and hand intact.
	float hem = max(0.,633.-p.y);
	float edge = 611.-p.x-.0026*hem*hem+4.*sin(hem*.11)+3.*sin(hem*.21);
	if (p.y > 431.) a *= smoothstep(-1.,1.,edge);
	a *= step(.015,f.y) * step(f.y,.989);
	// Estimate local relief from neighbouring brushwork and silhouette.
	vec2 dx = vec2(2.5*texel.x,0.);
	vec2 dy = vec2(0.,2.5*texel.y);
	vec4 west = textureLod(TEXTURE,UV-dx,1.);
	vec4 east = textureLod(TEXTURE,UV+dx,1.);
	vec4 north = textureLod(TEXTURE,UV-dy,1.);
	vec4 south = textureLod(TEXTURE,UV+dy,1.);
	vec2 slopes = vec2(value(west.rgb-east.rgb),value(south.rgb-north.rgb));
	float side = left_hand ? -1. : 1.;
	slopes.x *= side;
	vec3 n = normalize(vec3(slopes*1.35,1.));
	vec3 light = vec3(.30,.319,.395);
	for (int i=3;i<23;i++) {
		vec3 offset = points[i].xyz-vec3(.31*side,-.22,-.44);
		float sq = dot(offset,offset);
		float reach = points[i].w;
		if (sq >= reach*reach) continue;
		float incidence = max(.06,dot(n,normalize(offset))*.5+.48);
		light += .374*incidence*radiance[i]*(1.-sq/(reach*reach))/(1.+.8*sq);
	}
	vec2 from = vec2(201.,187.)-p;
	float strength = power*(1.+.049*sin(clock*39.))/(1.+dot(from,from)*.000026);
	float rim = clamp(1.-min(min(north.a,west.a),min(south.a,east.a)),0.,1.);
	float facing = max(0.,dot(n,normalize(vec3(from.x*side,-from.y,100.))));
	light += tint*strength*(.37+1.96*facing);
	vec3 lit = paint.rgb*sqrt(light);
	lit = min(lit,vec3(.72))+(1.-exp(-max(lit-.72,vec3(0.))*3.))*.28;
	lit += tint*strength*(.27*pow(facing,6.)+.62*rim);
	if (classic) lit += .45*(floor(16.*value(lit)+.5)/16.-value(lit));
	COLOR = vec4(lit*a,a);
}
