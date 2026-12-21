// Additional slots for the fitting lab, inactive in all single-ring scenes.
uniform bool wardrobe = false;
uniform bool original_layers = false;
uniform bool study_ink = false;
uniform vec4 ink_basis[4]; // native centre, width and height in local skin space
uniform vec4 ink_angle;
uniform sampler2D dorsum_art : filter_linear_mipmap,repeat_disable;
uniform bool cuff_on = true;
uniform sampler2D untattooed_sheet : filter_linear_mipmap,repeat_disable;
uniform sampler2D untattooed_channel : filter_linear_mipmap,repeat_disable;
uniform vec4 anchors[12];
uniform vec3 fits[12];
uniform vec4 sizes[3];    // ink extent, then native size
uniform vec3 bands[3];    // width, rigid fraction and ornament enabled
uniform sampler2D index_art : filter_linear_mipmap,repeat_disable;
uniform sampler2D middle_art : filter_linear_mipmap,repeat_disable;
uniform sampler2D thumb_art : filter_linear_mipmap,repeat_disable;

void wear_cuff(vec2 p, vec2 uv, inout vec4 skin, inout vec3 detail) {
    // Both sides use the same inward-facing wrist coordinates as the rig.
    // Follow the painted top lip so even the long Channel rays stay out.
    vec2 d = p-wrist();
    vec3 lip;
    if (pose==3) lip = right_hand ? vec3(-12.,-32.,.0062) : vec3(-14.,-28.,.0049);
    else if (pose==2) lip = right_hand ? vec3(-1.,-43.,.009) : vec3(11.,-45.,.008);
    else lip = right_hand ? vec3(-3.,pose==1 ? -40. : -38.,.012) : vec3(18.,-46.,.011);
    float u = max(d.x-lip.x,0.);
    float top = lip.y+lip.z*u*u;
    // Include the contact shadow under both points and blend on cloth.
    float v = d.x-(right_hand ? 0. : 9.);
    float hem = (pose==3 ? 78. : 49.)+.009*v*v;
    float width = pose==3 ? 100. : (pose==2 ? 104. : 94.);
    float mask = smoothstep(-3.,0.,d.y-top)
        * (1.-smoothstep(0.,8.,d.y-hem))
        * (1.-smoothstep(width-8.,width,abs(d.x)))
        * (1.-smoothstep(93.,105.,d.y));
    if (mask<=0.) return;
    vec4 cuff = pose==3 ? paint(bare_cupped,uv,classic) : paint(bare_sheet,uv,classic);
    vec3 metal = pose==3 ? paint(bare_cupped_detail,uv,false).rgb : paint(bare_detail,uv,false).rgb;
    skin = mix(skin,cuff,mask);
    detail = mix(detail,metal,mask);
}

void cloth(vec2 p, vec2 uv, inout vec4 skin, inout vec3 detail) {
    // Limit replacement to the immediate wrist. Preserve the fingers and the current ink.
    vec2 delta = p-wrist();
    vec2 d = vec2(dot(delta,vec2(.78,.626)),dot(delta,vec2(-.626,.78)));
    float fade = 1.-smoothstep(.72,1.,length((d-vec2(16.,13.))/vec2(127.,96.)));
    if (fade<.001) return;
    vec4 patch_color = pose==3 ? paint(bare_cupped,uv,classic) : paint(bare_sheet,uv,classic);
    patch_color.a = smoothstep(.64,.95,patch_color.a);
    skin = mix(skin,patch_color,fade);
    detail = mix(detail,vec3(.50,.50,.75+.23*patch_color.b),fade);
}

void clean_skin(vec2 p, vec2 uv, inout vec4 skin, inout vec3 detail) {
    // Replace any stars or moons painted on either hand before inking it.
    float ratio = pose==3 ? 1672./1024. : 1.;
    p *= ratio;
    vec2 l = pose==0 ? vec2(265.,171.) : (pose==1 ? vec2(270.,175.) :
         (pose==2 ? vec2(257.,228.) : vec2(269.,440.)));
    vec2 r = pose==0 ? vec2(242.,187.) : (pose==1 ? vec2(252.,188.) :
         (pose==2 ? vec2(242.,234.) : vec2(264.,479.)));
    vec2 diff = (p-(right_hand ? r : l))/ratio;
    float clean = 1.-smoothstep(54.,72.,length(diff));
    // The old ink also extends along the right index in Rest.
    if (pose==0 && right_hand) clean=max(clean,patch(p,vec2(321.,118.),vec2(25.,24.)));
    if (clean>.001) {
        vec4 bare = pose==3 ? paint(untattooed_channel,uv,classic) : paint(untattooed_sheet,uv,classic);
        float fill = smoothstep(.60,.97,bare.a)*clean;
        skin.rgb = mix(skin.rgb,bare.rgb,fill);
        detail = mix(detail,vec3(.50,.50,.72+.26*bare.b),fill);
    }
    if(!study_ink || right_hand || skin.a<.2) return;
    // The open palm is the master painting. Reconstruct the local tangent
    // coordinates of the back of the hand, then sample the same painted skin.
    vec4 box = ink_basis[pose];
    float theta = ink_angle[pose];
    vec2 side = vec2(cos(theta),sin(theta));
    vec2 d = p - box.xy;
    vec2 local = vec2(dot(d,side),dot(d,vec2(-side.y,side.x)))/box.zw;
    if(any(greaterThan(abs(local),vec2(.38)))) return;
    if(pose!=2) {
        // The far edge rolls away from the viewer and the wrist narrows.
        local.x = local.x / max(.56,1.+.69*local.x-.33*local.y);
        local.y += .10*local.x-.34*local.x*local.x;
    }
    vec2 base = vec2(cos(ink_angle.z),sin(ink_angle.z));
    vec2 q = base*local.x+vec2(-base.y,base.x)*local.y;
    float blend = 1.-smoothstep(.225,.285,length(q-vec2(0.,.016)));
    if(blend>.001) {
        vec2 st = vec2(.25,.75)+q*.5;
        float lod = log2(float(textureSize(dorsum_art,0).x)*.5*ratio/(min(box.z,box.w)*max(.05,pixel_scale)));
        vec3 pigment = textureLod(dorsum_art,st,max(0.,lod-.25)).rgb;
        // Transfer the painted marks into the value range of this hand.
        vec3 lit_paint = pigment*vec3(.923,.951,1.);
        float dark = 1.-smoothstep(.36,.64,pigment.r);
        vec3 wash = mix(skin.rgb,lit_paint,mix(.32,1.,dark));
        skin.rgb = mix(skin.rgb,wash,blend);
    }
}

float behind_right_index(vec2 h) {
    float y = clamp(h.y,290.,380.);
    float d = max(y-340.,0.);
    float edge = 441.6-.5*(y-290.)-5.2*smoothstep(316.,334.,y)+.006*d*d;
    return smoothstep(edge+.5,edge+2.,h.x);
}

void wear_one(vec2 p, int slot, float visible, sampler2D img, inout vec4 skin, inout vec3 detail) {
    vec3 cfg = bands[slot];
    if(cfg.x<=0.) return;
    int index = slot*4+pose;
    float ratio = pose==3 ? 1672./1024. : 1.;
    apply_wearable(p,anchors[index],fits[index],visible,pixel_scale/ratio,
        right_hand ? -1. : 1.,cfg.x,cfg.z>.5,img,sizes[slot].xy,sizes[slot].zw,cfg.y,skin,detail);
}

void wear_set(vec2 p, vec2 uv, inout vec4 skin, inout vec3 detail) {
    if (original_layers) {
        clean_skin(p,uv,skin,detail);
        if (!cuff_on) cloth(p,uv,skin,detail);
    } else if (cuff_on) {
        wear_cuff(p,uv,skin,detail);
    }
    if(pose==3) p *= 1672./1024.;
    float middle_visible = pose==3 ? (right_hand ? behind_right_index(p) : behind_index(p))*smoothstep(.15,.80,skin.a) : 1.;
    wear_one(p,1,middle_visible,middle_art,skin,detail);
    wear_one(p,0,1.,index_art,skin,detail);
    wear_one(p,2,1.,thumb_art,skin,detail);
}
