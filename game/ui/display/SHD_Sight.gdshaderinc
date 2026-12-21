// The point and keyline share the same two-tone treatment at both resolutions.
vec3 sight_on_target(vec3 pigment, bool core) {
	if (core) { return vec3(1., .49, .13); }
	float value = dot(pigment, vec3(.27, .56, .17));
	vec3 ember = mix(vec3(.88,.25,.07), vec3(1.,.78,.40), smoothstep(.22,.62,value));
	ember = mix(ember, vec3(1.,.94,.72), smoothstep(.59,.86,value));
	return mix(pigment, ember, .95 * smoothstep(.08,.27,value));
}

vec4 sight_material(vec4 paint, vec2 uv, vec3 room, vec3 under, float radius, bool vector_art, bool targeting) {
	const vec3 LUMA = vec3(.21,.72,.07);
	float light = dot(room,LUMA);
	float wash = smoothstep(.12,.48,max(light,dot(under,LUMA)));
	if (targeting) { wash = max(wash, .58); }
	if (radius < 1.) {
		vec3 ivory = vec3(.953,.91,.78);
		return vec4(targeting ? sight_on_target(ivory,true) : ivory, 1.);
	}
	if (radius < 2.) {
		return vec4(.055,.037,.067,.75+.23*wash);
	}

	// Shade the engraving with the broad color of the surface behind it.
	// Keep the upper bevel warm and let the recesses fall into the stone.
	float metal = smoothstep(.12,.38,max(max(paint.r,paint.g),paint.b));
	if (vector_art) {
		paint.rgb = mix(vec3(dot(paint.rgb,LUMA)),paint.rgb,.83)*.83;
		paint.a *= mix(.48,.88,metal);
	}
	float bevel = dot(.5-uv,vec2(.06,.22));
	vec3 tint = room - light;
	vec3 lit = paint.rgb * (.80 + .32*smoothstep(.03,.46,light) + bevel);
	lit += .20*tint + .12*room*(1.-paint.rgb);
	if (targeting) { lit = sight_on_target(lit,false); }
	paint.rgb = mix(vec3(.052,.031,.061),lit,metal);
	// A sparse edge in the dark becomes a stronger keyline in direct light.
	paint.a = min(1.,paint.a*(1.+wash*mix(1.75,.22,metal)));
	return paint;
}
