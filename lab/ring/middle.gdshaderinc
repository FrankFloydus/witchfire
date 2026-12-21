// Trial only. All parts are painted in the same frame and receive the
// hand shader's normal lighting, cast heat, shadows and retro finish.
uniform sampler2D bare_sheet : filter_linear_mipmap,repeat_disable;
uniform sampler2D bare_cupped : filter_linear_mipmap,repeat_disable;
uniform sampler2D bare_detail : filter_linear_mipmap,repeat_disable;
uniform sampler2D bare_cupped_detail : filter_linear_mipmap,repeat_disable;
uniform bool show_original = false;
uniform bool equipped = false;
uniform bool painted_set = false;
uniform bool fitted_band = false;
uniform bool custom_face = false;
uniform sampler2D face_sheet : filter_linear_mipmap,repeat_disable;
uniform vec2 ink_extent = vec2(1.);
uniform vec2 head_size = vec2(23.,34.);
uniform float rigid_fraction = 1.;
uniform float band_width = 13.;
uniform vec4 finger_frames[4];
uniform vec3 profiles[4];


// The index crosses in front of the middle phalanx in the cupped drawing.
float behind_index(vec2 h) {
    float edge = 417.-.70*(h.y-267.)+.0012*pow(max(0.,h.y-276.),2.);
    return smoothstep(edge+.5,edge+2.,h.x);
}

#include "res://lab/ring/finger_projection.gdshaderinc"

void fit_middle(vec2 p, inout vec4 skin, inout vec3 detail) {
    float ratio = pose==3 ? 1672./1024. : 1.;
    p *= ratio;
    float visible = pose==3 ? behind_index(p)*smoothstep(.15,.80,skin.a) : 1.;
    apply_wearable(p,finger_frames[pose],profiles[pose],visible,pixel_scale/ratio,
                   1.,band_width,custom_face,face_sheet,ink_extent,head_size,
                   rigid_fraction,skin,detail);
}

float patch(vec2 p, vec2 c, vec2 radius_px) {
    return 1.-smoothstep(.76,1.,length((p-c)/radius_px));
}

float finger_patches(vec2 p, bool keep_middle) {
    // All coordinates are mirrored about the centre for the right hand.
    if (pose == 3) {
        p *= 1672./1024.;
        return max(patch(p,right_hand ? vec2(376.,314.) : vec2(349.,291.),vec2(67.,66.)),
                   patch(p,right_hand ? vec2(467.,540.) : vec2(450.,502.),vec2(53.,64.)));
    }
    if (pose == 0) {
        float centre = keep_middle ? 0. : patch(p,vec2(304.,101.),vec2(47.,40.));
        float thumb = patch(p,right_hand ? vec2(335.,221.) : vec2(356.,204.),vec2(30.,36.));
        return max(thumb,max(centre,patch(p,vec2(339.,124.),vec2(37.,52.))));
    }
    if (pose == 1) {
        float centre = keep_middle ? 0. : patch(p,right_hand ? vec2(297.,98.) : vec2(306.,83.),vec2(39.,37.));
        float thumb = patch(p,right_hand ? vec2(350.,266.) : vec2(382.,226.),vec2(27.,35.));
        float index = patch(p,right_hand ? vec2(348.,151.) : vec2(354.,117.),vec2(37.,38.));
        return max(thumb,max(centre,index));
    }
    float outer = patch(p,right_hand ? vec2(164.,149.) : vec2(179.,181.),vec2(38.,32.));
    float fourth = patch(p,vec2(225.,140.),vec2(35.,27.));
    float centre = keep_middle ? 0. : patch(p,right_hand ? vec2(276.,139.) : vec2(277.,129.),vec2(39.,37.));
    float thumb = patch(p,right_hand ? vec2(349.,282.) : vec2(381.,276.),vec2(30.,37.));
    float index = patch(p,right_hand ? vec2(320.,171.) : vec2(335.,165.),vec2(36.,34.));
    return max(thumb,max(index,max(outer,max(fourth,centre))));
}

// Source atlas holds the complete ring on the left middle finger in these
// three poses. Keep the original contribution exactly, including its relief.
float original_middle(vec2 p) {
    if(pose == 0) {
        float seat=patch(p,vec2(299.,98.),vec2(34.,31.));
        return seat*(1.-smoothstep(320.,324.,p.x-.24*(p.y-104.)));
    }
    if(pose == 1) return patch(p,vec2(305.,83.),vec2(34.,32.));
    if(pose == 2) return patch(p,vec2(277.,129.),vec2(33.,32.));
    return 0.;
}

void channel_middle(vec2 p, inout vec4 skin, inout vec3 detail) {
    // In the cupped drawing the index passes IN FRONT of the middle
    // finger. Only a foreshortened portion of the band peeks out beyond it.
    vec2 h = p*(1672./1024.);
    if(h.x < 369. || h.x > 441. || h.y < 261. || h.y > 353.) return;
    float visible = behind_index(h);
    vec2 d = h-vec2(397.,307.);
    vec2 side = vec2(dot(d,vec2(.885,.466)),dot(d,vec2(-.466,.885)));
    vec2 seat = vec2(351.,291.)+side/vec2(.74,.82);
    vec2 band = vec2(dot(side,vec2(.77,-.64)),dot(side,vec2(.64,.77)));
    float cover = visible*patch(band,vec2(-1.,0.),vec2(19.,46.));
    if(cover <= 0.) return;
    vec2 src = seat/vec2(1672.,941.);
    vec4 ring = paint(cupped,src,classic);
    float fitted = cover*ring.a*smoothstep(.15,.80,skin.a);
    skin.rgb = mix(skin.rgb,ring.rgb*.85,fitted);
    detail = mix(detail,paint(cupped_relief,src,false).rgb,fitted);
}

// Local X follows the finger. The relief map stores its vertical slope up,
// so the same inverse rotation carries Rest normals into the new pose.
vec2 ring_frame(vec2 d, vec2 axis) {
    return vec2(dot(d,axis),dot(d,vec2(-axis.y,axis.x)));
}

void rest_paint(vec2 source, vec2 turn, float mask, inout vec4 skin, inout vec3 detail) {
    if(mask<=0. || skin.a<.01) return;
    vec2 st = source/vec2(1024.,1536.);
    vec4 ink = paint(illustration,st,classic);
    vec3 surface = paint(relief,st,false).rgb;
    surface.rg = .5 + ring_frame(surface.rg-.5,turn);
    float cover = mask*ink.a*smoothstep(.04,.78,skin.a);
    skin.rgb = mix(skin.rgb,ink.rgb,cover);
    detail = mix(detail,surface,cover);
}

void engraved_index(vec2 p, inout vec4 skin, inout vec3 detail) {
    // Trace the engraved point and the return of the shank in Rest pixels.
    bool cupping = pose==3;
    vec2 origin = cupping ? vec2(359.,295.) : vec2(354.,117.);
    vec2 axis = cupping ? vec2(.544,-.839) : vec2(.882,-.472);
    vec2 q = ring_frame(p-origin,axis)/(cupping ? 1.72 : .98);
    if(abs(q.y)>22. || abs(q.x)>20.) return;
    float point = max(0.,10.-2.1*abs(q.y+8.8));
    float bend = .022*pow(max(q.y-4.,0.),2.);
    float edge = max(abs(q.y)-20.,max(-5.8-bend-q.x,q.x+bend-8.6-point));
    vec2 along = vec2(.8115,-.5846);
    vec2 source = vec2(339.,121.)+along*q.x+vec2(-along.y,along.x)*q.y;
    rest_paint(source,ring_frame(axis,along),1.-smoothstep(-.8,.65,edge),skin,detail);
}

// Native painted pixels. xy is where the thumb axis crosses the shank,
// zw points along the phalanx toward the nail.
vec4 thumb_frame(int phase) {
    if(phase==0) return vec4(360.,198.18,.940,-.342);
    if(phase==1) return vec4(385.5,229.34,.98952,-.14437);
    if(phase==2) return vec4(385.,272.5,.972,-.235);
    return vec4(463.,496.,.887,-.462);
}

void rest_thumb_band(vec2 q, vec2 axis, inout vec4 skin, inout vec3 detail) {
    // Channel has the complete engraved band, both lips and the contact shadow.
    // At the web the upper silhouette flattens. Follow the lower ink line
    // just past the near edge of the thumb so the shank turns out of sight.
    q.y *= q.y < 0. ? 1.16+.013*max(0.,-q.x) : .95;
    float bend = .014*q.y*q.y + .08*q.y;
    float edge = max(abs(q.x+bend)-10.,abs(q.y)-20.5);
    if(edge>1.5) return;
    vec4 band = thumb_frame(3);
    vec2 source = band.xy + 1.78*(band.zw*q.x+vec2(-band.w,band.z)*q.y);
    vec2 st = source/vec2(1672.,941.);
    vec4 ink = paint(cupped,st,classic);
    vec3 surface = paint(cupped_relief,st,false).rgb;
    surface.rg = .5 + ring_frame(surface.rg-.5,ring_frame(axis,band.zw));
    float cover = ink.a*(1.-smoothstep(-.8,1.5,edge));
    skin.rgb = mix(skin.rgb,ink.rgb,cover);
    skin.a = max(skin.a,cover);
    detail = mix(detail,surface,cover);
}

void thumb_emerald(vec2 p, inout vec4 skin, inout vec3 detail) {
    vec4 seat = thumb_frame(pose);
    vec2 d = (p-seat.xy)/(pose==3 ? 1.78 : 1.);
    if(dot(d,d)>30.*30.) return;
    if(pose==0) rest_thumb_band(ring_frame(d,seat.zw),seat.zw,skin,detail);

    // Rotate the Rest bezel about the centre of its green facets.
    vec2 turn = ring_frame(seat.zw,thumb_frame(0).zw);
    vec2 q = ring_frame(d,turn);
    vec2 radius_px = vec2(14.5,11.8);
    float edge = length(q/radius_px);
    float shadow = length((q-vec2(-.8,1.5))/radius_px);
    skin.rgb *= mix(.52,1.,smoothstep(.86,1.1,shadow));
    rest_paint(vec2(356.6,191.75)+q,turn,1.-smoothstep(.84,1.,edge),skin,detail);
}

void dress(vec2 p, vec2 uv, inout vec4 skin, inout vec3 detail) {
    bool kit = painted_set && !right_hand;
    bool wear = !right_hand && equipped;
    bool keep_middle = wear && !fitted_band;
    float remove;
    vec2 h = pose==3 ? p*(1672./1024.) : p;
    if(kit) {
        // Clear only the old thumb in Rest. The other poses keep their thumb bands.
        if(pose==0) remove = 1.-smoothstep(.85,1.,length((p-vec2(354.,203.))/vec2(25.,29.)));
        else if(pose==1) remove = patch(p,vec2(354.,117.),vec2(31.,32.));
        else if(pose==2) remove = max(patch(p,vec2(179.,181.),vec2(31.)),
                                      patch(p,vec2(225.,142.),vec2(30.,24.)));
        else remove = patch(h,vec2(349.,291.),vec2(67.,66.));
    } else {
        remove = finger_patches(p,keep_middle);
        // Neighbouring patches can still overlap the painted setting.
        if(keep_middle) remove *= 1.-original_middle(p);
    }
    if(remove > 0.) {
        vec4 bare = pose==3 ? paint(bare_cupped,uv,classic) : paint(bare_sheet,uv,classic);
        vec3 surface = pose==3 ? paint(bare_cupped_detail,uv,false).rgb : paint(bare_detail,uv,false).rgb;
        skin = mix(skin,bare,remove);
        detail = mix(detail,surface,remove);
    }
    if(kit) {
        if(pose==3) channel_middle(p,skin,detail);
        if(pose==1 || pose==3) engraved_index(h,skin,detail);
        thumb_emerald(h,skin,detail);
        return;
    }
    if(!wear) return;
    if(fitted_band) {
        fit_middle(p,skin,detail);
        return;
    }
    if(pose==3) channel_middle(p,skin,detail);
}
