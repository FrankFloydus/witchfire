shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://game/characters/witch/hands/materials/SHD_LegacyHand_Materials_Fire.gdshaderinc"

uniform vec3 witchfire = vec3(.035,1.,.555);
uniform vec3 void_tint = vec3(.52,.105,1.);
uniform float clock = 0.;
uniform float power = 1.;
uniform bool classic = false;

float hash2(vec2 v) {
    vec3 a = fract(v.xyx * vec3(.1031,.1030,.0973));
    a += dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}

float fog_noise(vec2 v) {
    vec2 i = floor(v), f = fract(v);
    f = f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),
        mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}

mat2 spin(float a) {
    return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void fragment() {
    vec2 p = (UV-.5)*vec2(4.4,-4.4);
    if (classic) p = (floor(p*23.)+.5)/23.;
    float r = length(p);
    if (r > 2.2) discard;
    float tick = classic ? floor(clock*22.)/22. : clock;
    float t = tick*2.35+.33*power;
    float z = sqrt(max(0.,1.-r*r*.85));
    vec2 q = spin(2.05*z-t*.63)*p*(3.7-z);
    float vapor = fog_noise(q+vec2(t*.67,0.));
    float grain = fog_noise(q*2.7+vec2(vapor*2.,t));
    float silk = fog_noise(q*6.4+grain*3.-t);
    float cloud = .56*vapor+.31*grain+.13*silk;
    float blend = smoothstep(-.4,.4,p.x+cloud-.48+.33*sin(p.y*4.+t));
    vec3 hue = mix(witchfire,void_tint,blend);
    float edge = abs(r-.94+.23*(cloud-.5));
    float rim = .004/(.004+edge*edge);
    float core = .039/(.012+r*r)*(.77+.41*grain);
    float veins = 1.-smoothstep(.003,.069,abs(cloud-.57));
    float disc = 1.-smoothstep(.84,1.,r+.22*(cloud-.5));
    float ribbons = 1.-smoothstep(.0,.113,abs(silk*.25+.75*grain-.5));
    float hot = core+rim*(.24+.88*grain)+disc*(veins*.68+.27*ribbons+.52*cloud*cloud);
    float falloff = 1.-smoothstep(1.,2.15,r);
    float angle = (atan(p.y,p.x)+t*.32)*1.27324+.26*grain;
    float crown = flame(vec2(fract(angle+.55*r)-.5,(r-.72)*1.05),tick*17.);
    vec2 axis = abs(spin(.22)*p);
    float glint = exp(-6.*axis.x-72.*axis.y)+exp(-15.*axis.y-69.*axis.x);
    vec3 col = vec3(.5*glint)+falloff*(hue*(hot+.128+crown*1.24)
        +hot*hot*.20+vec3(.039,.017,.089)*disc);
    COLOR = vec4(col,min(1.,.98*disc+crown*.82))*smoothstep(0.,.11,power);
}
