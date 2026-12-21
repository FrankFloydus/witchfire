shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D ink : filter_linear_mipmap,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_disable;
uniform vec3 key = vec3(-0.4,0.15,1.0);
uniform vec3 radiance = vec3(6.0,5.75,5.6);
uniform float reach = 6.0;
uniform float edge_shade : hint_range(0,0.4) = 0.075;

// Lay the crescent on a single dorsal chart. Fade into the Rest details
// on the fingers. Recreate the thin outer glint from the posed normal.
void fragment() {
	vec2 px = UV * vec2(1024.,1536.);
	bool cloth = COLOR.r > .5;
	bool nail = !cloth && COLOR.g < .5;
	vec4 paint = texture(ink,UV);
	vec3 relief = texture(grain,UV).rgb;
	if (cloth) {
		float seam = 100.;
		if (px.y > 267.) {
			float hem = 480.-px.y;
			seam = px.x-19.-.00186*hem*hem+4.*sin(.101*hem)+3.2*sin(.235*hem+.2);
		}
		if (paint.a < .4 || seam < 0.) discard;
		paint.rgb *= .7+.3*smoothstep(0.,15.,seam);
	} else if (nail) {
		paint.rgb = mix(vec3(.12,.03,.18),paint.rgb,paint.a);
	} else {
		float back = smoothstep(1145.,1195.,px.y)*(1.-smoothstep(309.,351.,px.x));
		vec2 chart = px;
		chart.x = mix(px.x, 196. + (px.x-207.)*.79, back);
		chart.y += (4. + .265 * (px.y-1221.) - .07*(px.x-280.)) * back;
		chart.x += (4. - .14*(px.y-1221.))*back;
		chart.y = mix(chart.y, 1278. + (chart.y-1278.)*.26, smoothstep(1268.,1294.,chart.y)*back);
		vec2 coord = chart / vec2(1024.,1536.);
		vec4 open = texture(ink,coord);
		vec4 detail = texture(ink,UV2);
		vec3 hide = texture(ink,(vec2(354.,1281.) + (px-vec2(260.,1215.))*vec2(.17,.18))/vec2(1024.,1536.)).rgb;
		float ok = smoothstep(.44,.9,open.a)*smoothstep(.55,.93,COLOR.g);
		paint.rgb = mix(hide,open.rgb,ok);
		relief = mix(vec3(.5,.5,.75),texture(grain,coord).rgb,ok);
		float green = smoothstep(-.041,.080,detail.g-detail.r);
		float crease = 1.-smoothstep(.19,.34,detail.r);
		green = max(green, crease*smoothstep(316.,328.,px.x));
		float base = smoothstep(291.,315.,px.x) * smoothstep(1178.,1227.,px.y);
		base = max(base, smoothstep(1252.,1296.,px.y));
		// Do not duplicate the star beside the web of the thumb.
		float stamp = 1.-smoothstep(.86,1.05,length((UV2*vec2(1024.,1536.)-vec2(271.,175.))/vec2(33.,45.)));
		base = max(base, smoothstep(317.,330.,px.x) * stamp);
		float coverage = COLOR.b * smoothstep(.5,.99,detail.a) * (1.-green) * max(1.-back,base);
		paint.rgb = mix(paint.rgb,detail.rgb,coverage);
		paint.rgb = mix(paint.rgb,hide,stamp * smoothstep(310.,328.,px.x) * (1.-smoothstep(.15,.43,paint.r)));
		relief = mix(relief,texture(grain,UV2).rgb,coverage);
		paint.rgb = mix(paint.rgb,hide,smoothstep(-.04,.094,paint.g-paint.r));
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
		float facing = clamp(dot(NORMAL, normalize(vec3(-.25,.78,.62))),0.,1.);
		lit *= .705+.295*facing;
		if (nail) {
			lit *= 1.29;
			float line = 1.-smoothstep(.015,.16,abs(dot(NORMAL, normalize(vec3(.13,-.53,.84)))-.76));
			lit += line*vec3(.25,.135,.29)*smoothstep(.1,.8,NORMAL.z);
		} else {
			lit = mix(lit,vec3(.078,.038,.088),.62*(1.-smoothstep(.0,.24,NORMAL.z)));
		}
		lit *= .49+.51*smoothstep(.04,.40,NORMAL.z);
		float rim = smoothstep(.53,.924,dot(NORMAL,normalize(vec3(-.9,.45,.06))));
		lit += vec3(.17,.61,.41)*rim * (1.-smoothstep(.09,.50,NORMAL.z));
	}
	ALBEDO = OUTPUT_IS_SRGB ? lit : mix(lit / 12.92, pow((lit+.055)/1.055,vec3(2.4)), step(vec3(.04045),lit));
}
