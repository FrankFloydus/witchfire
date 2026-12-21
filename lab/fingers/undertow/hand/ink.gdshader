shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec4 points[23];
uniform vec3 radiance[23];
uniform vec3 tint = vec3(.525,.145,1.);
uniform float power : hint_range(0.,1.) = 0.;
uniform float clock = 0.;
uniform vec2 strain = vec2(0.);
uniform bool classic = false;
uniform bool left_hand = false;
uniform bool turning = false;

float value(vec3 rgb) {
	return dot(rgb,vec3(.25,.65,.1));
}

// The index and thumb have room to move at the top of the open palm.
// The two wrists keep different phases even in a simultaneous preview.
varying vec4 curl;
varying vec2 foreshortening;

void vertex() {
	float beat = 6.6*clock + .52*sin(2.84*clock) + (left_hand ? 1.24 : 0.);
	vec2 bend = smoothstep(.015,.21,power) * vec2(
		smoothstep(-.7,.98,-cos(beat)),
		smoothstep(-.57,.96,-cos(beat-.88)+.16*sin(8.7*clock))
	);
	// Positive pressure closes the gap. The left sprite mirrors the drawing
	// and both rotations together, so each wrist uses the same local signs.
	vec2 angle = vec2(.093,.085)*bend + vec2(.055,-.047)*clamp(strain,-1.,1.);
	curl = vec4(cos(angle)-1., sin(angle));
	foreshortening = 1./cos(vec2(.245,.179)*bend)-1.;
}

// Inverse rotation and projection at a crease. Taper into the painted
// joint and the transparent gutter. No influence past the finger webs.
vec2 flex(vec2 p, vec2 joint, vec2 claw, bool index_finger, vec2 turn, float depth) {
	vec2 v = p-joint;
	vec2 axis = normalize(claw-joint);
	float along = dot(v,axis);
	float across = dot(v,vec2(-axis.y,axis.x));
	float length_px = length(claw-joint);
	float weight = smoothstep(12.,28.,along)*(1.-smoothstep(length_px+6.,length_px+32.,along));
	// The middle claw sits just across the narrow gap by the index.
	// Taper inside that gap and keep the proximal phalanges still.
	float inner = index_finger ? smoothstep(-21.,-21.+clamp(.30*along+2.5,6.,23.),across)
		: smoothstep(-48.,-25.,across);
	float width = index_finger ? 23. : 30.;
	float margin = 16.+6.*smoothstep(22.,70.,along);
	weight *= inner*(1.-smoothstep(width,width+margin,across));
	vec2 delta = turn.x*v + turn.y*vec2(v.y,-v.x);
	return weight * (delta + axis*dot(v+delta,axis)*depth);
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV*2.);
	vec2 lo = .5*cell;
	vec2 hi = lo+.5;
	vec2 p = (UV-lo)/texel;
	vec2 at = p;
	if (!turning && cell == vec2(0.)) {
		at += flex(p, vec2(183.,111.), vec2(123.,65.), true, curl.xz, foreshortening.x);
		at += flex(p, vec2(303.,88.), vec2(242.,16.), false, curl.yw, foreshortening.y);
	}

	// Bound the mip footprint and all four relief taps to this cel.
	float pixel = max(length(dFdx(UV)/texel),length(dFdy(UV)/texel));
	float level = clamp(log2(pixel),0.,2.);
	vec2 uv = clamp(lo+at*texel,lo+4.*texel,hi-4.*texel);
	if (classic || level < .02) {
		level = floor(level+.5);
		vec2 dims = floor(exp2(-level)/texel+.001);
		uv = (floor(uv*dims)+.5)/dims;
	}
	vec4 paint = textureLod(TEXTURE,uv,level);
	float a = smoothstep(.075,.91,paint.a);
	vec2 border = min(UV-lo,hi-UV)/texel;
	a *= smoothstep(3.,4.,min(border.x,border.y));

	vec2 dx = vec2(2.5*texel.x,0.);
	vec2 dy = vec2(0.,2.5*texel.y);
	vec2 low = lo + 2.5*texel;
	vec2 high = hi - 2.5*texel;
	vec4 west = textureLod(TEXTURE,max(uv-dx,low),1.);
	vec4 east = textureLod(TEXTURE,min(uv+dx,high),1.);
	vec4 north = textureLod(TEXTURE,max(uv-dy,low),1.);
	vec4 south = textureLod(TEXTURE,min(uv+dy,high),1.);
	vec2 slopes = vec2(value(west.rgb-east.rgb),value(south.rgb-north.rgb));
	float side = left_hand ? -1. : 1.;
	slopes.x *= side;

	// Light the palm and fade the spell along the sleeve.
	vec2 lamp = turning ? vec2(237.,188.) : mix(vec2(219.,177.),vec2(187.,160.),cell.y);
	float cloth = smoothstep(13.,103.,p.x*.60+p.y-449.);
	paint.rgb *= mix(vec3(1.),vec3(.67,.69,.83),cloth);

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
	vec2 from = lamp-p;
	float strength = power*(1.+.049*sin(clock*39.))*(1.-.86*cloth)/(1.+dot(from,from)*.000044);
	float rim = clamp(1.-min(min(north.a,west.a),min(south.a,east.a)),0.,1.);
	float facing = max(0.,dot(n,normalize(vec3(from.x*side,-from.y,100.))));
	light += tint*strength*(.29+1.40*facing);
	vec3 lit = paint.rgb*sqrt(light);
	lit = min(lit,vec3(.72))+(1.-exp(-max(lit-.72,vec3(0.))*3.))*.28;
	lit += tint*strength*(.22*pow(facing,6.)+.62*rim);
	if (classic) lit += .45*(floor(16.*value(lit)+.5)/16.-value(lit));
	COLOR = vec4(lit*a,a);
}
