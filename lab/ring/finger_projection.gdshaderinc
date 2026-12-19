#ifndef HOLLOW_CHOIR_FINGER_PROJECTION
#define HOLLOW_CHOIR_FINGER_PROJECTION

// Invert an orthographic cylinder in the proximal phalanx frame. The two
// edges describe ellipses, with the far half occluded by the finger.
void wearable_shank(vec2 d, vec2 along, vec2 across, float ring_r, float pitch,
                    float width_px, float hand_sign, inout vec4 skin, inout vec3 detail) {
    float x = dot(d,across)/ring_r;
    if(abs(x)>1.06) return;
    float facing = sqrt(max(0.,1.-x*x));
    float size = ring_r/18.5;
    float half_width = width_px*.5*size;
    float axial = (dot(d,along)-ring_r*facing*sin(pitch))/cos(pitch);
    float edge = half_width-abs(axial);
    if(edge < -4.*size) return;
    float side = smoothstep(-.8,.7,ring_r*(1.-abs(x)));
    float cover = side*smoothstep(-.65,.65,edge);
    float shade = side*smoothstep(-3.3,.3,(edge+min(0.,-axial)) / size);
    skin.rgb *= 1.-.52*shade;
    if(cover<=0.) return;

    // Dark oxidized silver with a broad face, turned lips and two fine cuts.
    float rim = edge/size;
    float lip = 1.-smoothstep(.24,1.05,abs(rim-1.42));
    float cut = 1.-smoothstep(.22,.74,abs(rim-2.67));
    float polish = smoothstep(.16,1.12,rim)*(1.-.71*cut);
    float glint = exp(-24.*(x+.32)*(x+.32))+.36*exp(-75.*(x-.52)*(x-.52));
    float bevel = lip*(axial>0.?1.:.64);
    float shine = (.08+.26*facing+.31*glint+.42*bevel)*polish;
    vec3 metal = vec3(.064,.046,.069)+shine*vec3(.94,.89,.87);
    metal += vec3(.085,.116,.14)*pow(max(0.,-x),4.)*polish;
    vec2 n = across*x+along*(sign(axial)*.58*lip-facing*sin(pitch));
    vec3 surface = vec3(.5+.43*vec2(hand_sign*n.x,-n.y),.72+.28*polish);
    skin.rgb = mix(skin.rgb,metal,cover);
    skin.a = max(skin.a,cover);
    detail = mix(detail,surface,cover);
}

// A rigid tangent plate. The forehead points up the bone even as the ring
// rolls away. Only the wings beyond the two temples follow the curved shank.
void wearable_head(vec2 d, vec2 along, vec2 across, float ring_r, float yaw,
                   float pitch, float density, float hand_sign, sampler2D art,
                   vec2 extent, vec2 dimensions, float rigid_part,
                   inout vec4 skin, inout vec3 detail) {
    vec2 span = dimensions*(ring_r/18.5);
    float run = dot(d,across);
    float sine = sin(yaw);
    float face = max(.01,cos(yaw));
    float lateral = run/face;
    float depth = -lateral*sine;
    float visibility = 1.;
    float hinge = .5*span.x*rigid_part;
    if(rigid_part<1. && abs(lateral)>hinge) {
        float join = sign(lateral)*hinge;
        float bend_r = ring_r*(lateral*sine>0. ? .68 : 1.15);
        float roll = sine+(run-join*face)/bend_r;
        if(abs(roll)>=1.) return;
        float front = sqrt(1.-roll*roll);
        lateral = join+bend_r*(asin(roll)-yaw);
        depth = -join*sine+bend_r*(front-face);
        visibility = smoothstep(0.,.26,front);
        sine = roll;
        face = front;
    }
    float axial = (dot(d,along)-depth*sin(pitch))/cos(pitch);
    vec2 q = vec2(lateral,-axial)/span;
    if(any(greaterThan(abs(q),vec2(.58)))) return;
    vec2 uv = q*extent + vec2(.5,rigid_part<1. ? .508 : .5);
    float lod = max(0.,log2(float(textureSize(art,0).x)*extent.x/(density*span.x))-.55);
    vec4 motif = textureLod(art,uv,lod);
    float contact = textureLod(art,uv+vec2(-.009,-.042),lod+.68).a;
    skin.rgb *= 1.-.53*contact*visibility;
    float coverage = smoothstep(.26,.65,motif.a)*visibility;
    vec3 inky = clamp((motif.rgb-.23)*1.23+.16,vec3(0.),vec3(1.));
    inky *= .58+.42*smoothstep(.04,.62,face);
    vec2 n = across*sine-along*(face*sin(pitch));
    vec2 slope = .38*vec2(hand_sign*n.x,-n.y);
    float high = dot(inky,vec3(.25,.65,.1));
    detail = mix(detail,vec3(.5+slope,.74+.26*high),coverage);
    skin.rgb = mix(skin.rgb,inky,coverage);
    skin.a = max(skin.a,coverage);
}

// Coordinates are native sheet pixels, X pointing inward for either hand.
// bone.xy is the band centre on the bone and bone.zw points toward the tip.
// profile = (radius in pixels, roll in degrees, tilt in degrees).
// hand_sign is +1 on the left and -1 on the mirrored right. width_px and
// dimensions use a 37 pixel reference diameter. Pass an occlusion mask in
// visible, and the number of screen pixels per native pixel in density.
void apply_wearable(vec2 p, vec4 bone, vec3 profile, float visible, float density,
                    float hand_sign, float width_px, bool has_head, sampler2D art,
                    vec2 extent, vec2 dimensions, float rigid_part,
                    inout vec4 skin, inout vec3 detail) {
    if(visible<=0. || profile.x<1. || distance(p,bone.xy)>profile.x*3.5) return;
    vec2 along = bone.zw;
    vec2 across = vec2(-along.y,along.x);
    float pitch = radians(clamp(profile.z,-80.,80.));
    float yaw = radians(clamp(profile.y,-89.,89.));
    vec4 old_skin = skin;
    vec3 old_detail = detail;
    vec2 d = p-bone.xy;
    wearable_shank(d,along,across,profile.x,pitch,width_px,hand_sign,skin,detail);
    if(has_head) {
        vec2 seat = profile.x*(across*sin(yaw)+along*cos(yaw)*sin(pitch));
        wearable_head(d-seat,along,across,profile.x,yaw,pitch,max(.01,density),
                      hand_sign,art,extent,dimensions,rigid_part,skin,detail);
    }
    skin = mix(old_skin,skin,visible);
    detail = mix(old_detail,detail,visible);
}

#endif
