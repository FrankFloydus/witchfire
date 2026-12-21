shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D ink : filter_linear_mipmap,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_disable;
uniform vec3 key = vec3(-0.4,0.15,1.0);
uniform vec3 radiance = vec3(6.0,5.75,5.6);
uniform float reach = 6.0;
uniform float edge_shade : hint_range(0,0.4) = 0.075;

void fragment() {
	vec2 px=UV*vec2(1024.,1536.);
	bool cloth=COLOR.r>.5;
	bool nail=!cloth && COLOR.g<.5;
	vec4 paint = texture(ink,UV);
	vec3 relief = texture(grain,UV).rgb;
	if (cloth) {
		float seam=100.;
		if (px.y>267.) {
			float hem=480.-px.y;
			seam=px.x-19.-.00186*hem*hem+4.*sin(.101*hem)+3.2*sin(.235*hem+.2);
		}
		if (paint.a<.4 || seam<0.) discard;
		paint.rgb*=.7+.3*smoothstep(0.,15.,seam);
	} else if (nail) {
		paint.rgb = mix(vec3(.12,.03,.18),paint.rgb,paint.a);
	} else {
		vec2 patch=vec2(356.,1282.)+vec2(.13,-.04)*(px.x-260.)+vec2(-.07,-.04)*(px.y-1180.);
		vec3 hide=texture(ink,patch/vec2(1024.,1536.)).rgb;
		float source=smoothstep(.35,.9,paint.a)*smoothstep(.55,.93,COLOR.g);
		paint.rgb=mix(hide,paint.rgb,source);
		relief=mix(vec3(.5,.5,.75),relief,source);
		vec4 detail=texture(ink,UV2);
		float w=COLOR.b*smoothstep(.5,.99,detail.a);
		// Avoid repeating the crescent under the painted outer edge.
		if(px.y>1160. && px.y<1280. && px.x>184. && px.x<320.) {
			paint.rgb=mix(hide,paint.rgb,.23);
		}
		vec3 dye=detail.rgb;
		if (dye.g>dye.r && dye.g>dye.b) {
			dye=mix(hide,dye,smoothstep(.38,.93,-NORMAL.x));
		}
		paint.rgb=mix(paint.rgb,dye,w);
		relief=mix(relief,texture(grain,UV2).rgb,w);
	}
	vec2 slope = relief.rg * 2. - 1.;
	vec3 n = vec3(slope, sqrt(max(0.,1.-dot(slope,slope))));
	vec3 offset = key - vec3(-.31,-.22,-.44);
	float sq = dot(offset,offset);
	float incidence = max(.06,dot(n,normalize(offset))*.5+.48);
	vec3 lighting = vec3(.30,.319,.395) + .374*incidence*radiance*max(0.,1.-sq/(reach*reach))/(1.+.8*sq);
	vec3 lit = paint.rgb*sqrt(lighting)*(.6+.42*relief.b);
	lit = min(lit,vec3(.72))+(1.-exp(-max(lit-.72,vec3(0.))*3.))*.28;
	lit *= 1.-edge_shade*(1.-smoothstep(.06,.53,NORMAL.z));
	if (!cloth) {
		float facing=clamp(dot(NORMAL, normalize(vec3(-.25,.78,.62))),0.,1.);
		lit*=.82+.29*facing;
		if (!nail) {
			lit=mix(lit,vec3(.078,.038,.088),.62*(1.-smoothstep(.0,.24,NORMAL.z)));
		}
		if (nail) {
			lit*=1.3;
			float line=1.-smoothstep(.015,.16,abs(dot(NORMAL, normalize(vec3(.13,-.53,.84)))-.76));
			lit+=line*vec3(.25,.135,.29)*smoothstep(.1,.8,NORMAL.z);
		}
		lit*=.49+.51*smoothstep(.04,.40,NORMAL.z);
		lit+=vec3(.055,.185,.115)*smoothstep(.72,.96,dot(NORMAL,normalize(vec3(-.9,.45,.06))));
	}
	// Match the canvas hand shader's sRGB output under Forward+.
	ALBEDO = OUTPUT_IS_SRGB ? lit : mix(lit / 12.92, pow((lit+.055)/1.055,vec3(2.4)), step(vec3(.04045),lit));
}
