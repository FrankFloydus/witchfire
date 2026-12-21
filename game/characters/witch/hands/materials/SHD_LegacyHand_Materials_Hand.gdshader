shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

#include "res://game/characters/witch/hands/materials/SHD_LegacyHand_Materials_Fire.gdshaderinc"

uniform sampler2D illustration : filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
uniform sampler2D cupped : filter_linear_mipmap, repeat_disable;
uniform sampler2D cupped_relief : filter_linear_mipmap, repeat_disable;
uniform vec4 points[23];
uniform vec3 radiance[23];
uniform float clock = 0.;
uniform float radius = 94.;
uniform float pixel_scale = 1.;
uniform float sleeve_extra = 0.;
uniform bool classic = false;
uniform bool right_hand = false;
uniform int pose : hint_enum("Rest", "Clasp", "Push", "Channel") = 0;
uniform float heat : hint_range(0.0,1.0) = 0.0;
uniform vec3 tint = vec3(.042, 1., .48);

// Match the reference's nearest magnification and trilinear minification.
// The relief maps are half the size of the color sheets.
vec4 paint(sampler2D image, vec2 uv, bool pixelated) {
    float lod = log2(float(textureSize(image,0).x)/(1024.*pixel_scale));
    if (pixelated || lod <= 0.) {
        int level = max(0, int(floor(lod+.5)));
        ivec2 size = textureSize(image,level);
        return texelFetch(image,clamp(ivec2(uv*vec2(size)),ivec2(0),size-1),level);
    }
    return mix(textureLod(image,uv,floor(lod)),textureLod(image,uv,ceil(lod)),fract(lod));
}

// Local coordinates use the painted wrist as the pivot, even when the
// fingers switch to the second, higher-resolution sheet for channeling.
vec2 wrist() {
    if (pose == 1) return right_hand ? vec2(179.,279.) : vec2(175.,268.);
    if (pose == 2) return right_hand ? vec2(169.,332.) : vec2(175.,316.);
    if (pose == 3) return right_hand ? vec2(127.,381.) : vec2(130.,364.);
    return vec2(175.,275.);
}

float tongue(vec2 offset, vec2 span, float bend, float phase) {
    vec2 q = offset * vec2(1.,-1.) / (span * (.43+.64*sqrt(heat)));
    q.x -= q.y * (bend+.10*sin(clock*11.+phase+q.y*4.));
    q.y *= 1.+.065*sin(clock*17.+phase);
    return flame(q, clock*15.+(right_hand ? 2. : -2.)+phase);
}

float fingers(vec2 p) {
    vec2 a, b, c, d, e;
    if (pose == 2) {
        a = right_hand ? vec2(316.,55.) : vec2(302.,51.);
        b = right_hand ? vec2(381.,104.) : vec2(384.,93.);
        c = right_hand ? vec2(425.,269.) : vec2(422.,264.);
        d = right_hand ? vec2(225.,77.) : vec2(225.,74.);
        e = right_hand ? vec2(161.,143.) : vec2(165.,141.);
    } else if (pose == 3) {
        a = right_hand ? vec2(322.,118.) : vec2(313.,99.);
        b = right_hand ? vec2(342.,203.) : vec2(337.,182.);
        c = right_hand ? vec2(312.,247.) : vec2(306.,219.);
        d = right_hand ? vec2(361.,293.) : vec2(352.,272.);
        e = right_hand ? vec2(262.,273.) : vec2(267.,248.);
    } else {
        a = right_hand ? vec2(378.,75.) : vec2(377.,46.);
        b = right_hand ? vec2(415.,162.) : vec2(413.,121.);
        c = right_hand ? vec2(399.,243.) : vec2(414.,216.);
        d = right_hand ? vec2(296.,104.) : vec2(296.,84.);
        e = right_hand ? vec2(234.,177.) : vec2(244.,163.);
    }
    return tongue(p-a,vec2(103.,142.),.27,0.)
         + tongue(p-b,vec2(99.,103.),.67,3.)
         + tongue(p-c,vec2(91.,96.),.73,5.)
         + tongue(p-d,vec2(107.,122.),.34,7.)
         + tongue(p-e,vec2(87.,104.),.12,2.);
}

// Add room below the cuff for high wrist settings. Preserve the mapping
// above the sleeve and keep the last texel row beyond the camera.
void vertex() {
    VERTEX.y += UV.y * sleeve_extra;
    UV.y *= 1. + sleeve_extra / 840.;
}

void fragment() {
    bool channel = pose == 3;
    vec2 local = UV * vec2(800.,840.) - vec2(400.,550.);
    vec2 claw = wrist() + vec2(right_hand ? -local.x : local.x, local.y);
    float h = channel ? 941.*1024./1672. : (pose == 2 ? 530. : 490.);
    if (sleeve_extra > 0.) {
        float hem = h - 126.;
        claw.y -= max(0., claw.y - hem) * sleeve_extra / (126. + sleeve_extra);
    }
    float margin = step(.001,heat);
    if (claw.x<0. || claw.x>=512.+68.*margin || claw.y< -135.*margin || claw.y>=h) discard;
    vec2 pixel = vec2(right_hand ? 1024.-claw.x : claw.x, claw.y);
    vec2 uv = channel ? pixel/vec2(1024.,h) :
        (pixel+vec2(0.,500.*float(pose)))/vec2(1024.,1536.);
    vec4 skin = channel ? paint(cupped,uv,classic) : paint(illustration,uv,classic);
    if (claw.x<0. || claw.x>=512. || claw.y<0. || claw.y>=h) skin.a=0.;
    if (skin.a<.004 && heat<.001) discard;
    float alpha = smoothstep(.04,.87,skin.a);
    float seam = 100.;
    if (!channel && claw.y>h-223.) {
        float hem = h-10.-claw.y;
        seam = claw.x-19.-.00186*hem*hem+4.*sin(.101*hem)+3.2*sin(.235*hem+.2);
        alpha *= smoothstep(-.7,.7,seam);
    }
    float coverage = alpha;
    vec3 result = vec3(0.);
    if (heat>.001) {
        float fire_power = fingers(claw);
        if (channel) fire_power *= .18;
        float intensity = clamp(fire_power,0.,1.3);
        vec2 off = (claw-(channel ? vec2(367.,192.) : vec2(347.,126.)))/vec2(148.,142.);
        float haze = .172*exp(-dot(off,off)*1.74);
        float glow = smoothstep(.0,.32,heat)*(.63+.37*heat);
        coverage += (1.-alpha)*glow*.75*intensity;
        result = glow*(tint*(haze+1.27*intensity)+.33*intensity*intensity)*(1.-.86*alpha);
    }
    if (alpha>.001) {
        vec3 relief_tex = channel ? paint(cupped_relief,uv,false).rgb : paint(relief,uv,false).rgb;
        vec2 slope = relief_tex.rg*2.-1.;
        vec3 n = vec3(slope, sqrt(max(0.,1.-dot(slope,slope))));
        vec2 light_source = channel ? vec2((right_hand ? 362. : 356.)+.92*radius,190.) : vec2(456.,141.);
        if (pose==2) light_source = right_hand ? vec2(366.,194.) : vec2(374.,187.);
        vec2 delta = (light_source-claw)*vec2(right_hand ? -1. : 1.,-1.);
        float power = heat*(1.+.052*sin(clock*39.))/(1.+dot(delta,delta)*.000032);
        float facing = max(0.,dot(n,normalize(vec3(delta,89.))));
        vec3 lighting = vec3(.30,.319,.395);
        vec3 lightpos = vec3(right_hand ? .31 : -.31,-.22,-.44);
        for (int i=3;i<23;i++) {
            vec3 offset = points[i].xyz-lightpos;
            float sq = dot(offset,offset);
            float reach = points[i].w;
            if (sq>=reach*reach) continue;
            float incidence = max(.06,dot(n,normalize(offset))*.5+.48);
            lighting += .374*incidence*radiance[i]*(1.-sq/(reach*reach))/(1.+.8*sq);
        }
        lighting += tint*power*(.40+2.26*facing);
        vec3 lit = skin.rgb*sqrt(lighting)*(.6+.42*relief_tex.b);
        lit = min(lit,vec3(.72))+(1.-exp(-max(lit-.72,vec3(0.))*3.))*.28;
        lit += power*pow(facing,6.)*tint*.32;
        if (classic) {
            float value = dot(lit,vec3(.25,.65,.10));
            lit += .45*(floor(16.*value+.5)/16.-value);
        }
        result += lit*(.70+.30*smoothstep(0.,15.,seam))*alpha;
    }
    COLOR = vec4(result,coverage);
}
