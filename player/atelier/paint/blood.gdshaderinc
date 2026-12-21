// Shared by the game and Hand Atelier. Ink.rg is the flask coordinate before
// rolling the fabric. The blue channel holds the stationary glass reflections.
vec4 blood_surface(vec4 ink, vec2 down, float t, float lean, float glow) {
	vec2 p = (ink.rg - .5) * 2.4;
	vec2 q = vec2(dot(p, vec2(down.y, -down.x)), dot(p, down));
	float x = q.x;
	float wall = smoothstep(.56, 1., abs(x));
	float swell = .073 * sin(3.8*x + t*3.) + .042 * sin(6.7*x - t*4. + .8);
	float wave = swell + (.055 * sin(t*2.) + lean*.52) * x;
	float y = q.y + .115 - wave + wall*.10;
	float depth = max(0., y);
	float rim = length(p);
	float side = 1. - smoothstep(.68, 1.14, rim);
	float pool = smoothstep(-.018, .018, y);
	// The underside of the wave refracts two moving layers at different depths.
	float eddy = sin(6.*x + 4.*depth + 1.7*sin(t*2. - 6.*depth) + t);
	float vein = sin(13.*depth - 1.5*eddy + 3.*x + t*2.);
	float ripple = sin(23.*depth + 3.*vein - 2.*x - t*3.);
	float swirl = (.5+.5*eddy) * (.5+.5*vein) * (.75+.25*ripple);
	vec3 body = mix(vec3(.16,.003,.042),vec3(.69,.005,.056),side*.72);
	body += vec3(.38,.026,.008) * swirl;
	body += vec3(.28,.019,.004)*exp(-depth*5.);
	vec3 air = vec3(.155,.023,.056) + vec3(.19,.035,.038)*side;
	vec3 rgb = mix(air,body,pool);
	// A curved back lip, thin front reflection and a few bright drifting flecks.
	float lip = y+.105*(1.-x*x);
	float shine = exp(-85.*abs(lip))*.47 + exp(-66.*abs(y))*(.77+.22*eddy);
	float sparkle = 0.;
	for(int i=0;i<8;i++){
		float seed = float(i);
		float age = fract(t*.15915494*(1.+mod(seed,2.))+seed*.38196);
		vec2 center = vec2(.68*sin(seed*4.31)+.071*sin(age*7.+seed),.95-age);
		vec2 d = q-center;
		float r = .017 + .028*fract(.51+seed*.78);
		float bubble = length(d)/r;
		float vis = smoothstep(.0,.08,age)*(1.-smoothstep(.85,1.,age))*pool;
		rgb *= 1.-.56*(1.-smoothstep(.76,1.,bubble))*vis;
		sparkle += (1.-smoothstep(.13,.6,length(d/r+vec2(.31,.38))))*vis;
	}
	rgb += vec3(1.,.51,.34)*(shine+.76*sparkle);
	rgb += vec3(.84,.72,.83)*ink.b;
	float ember = exp(-5.*abs(y))*.56 + .48*swirl*pool;
	rgb += glow*vec3(.60,.065,.01)*ember;
	// Preserve the painted currents at the bottom, but cover the old horizontal
	// waterline near the shoulder of the vessel, including during a hard turn.
	float a = mix(.79,.93,pool) - .39*smoothstep(-.05,.72,p.y);
	a = mix(a,.98,1.-smoothstep(.07,.22,abs(p.y+.29)));
	return vec4(rgb, ink.a * max(a, min(1.,shine+ink.b)));
}
