shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D remains : source_color, filter_nearest, repeat_disable;
uniform int layer : hint_enum("Chunks", "Blood", "Mist", "Contact", "Pool") = 0;
uniform float fade : hint_range(0,1) = 1.0;
uniform float gain = 1.0;
varying vec4 crop;
varying float opacity;
varying float shadow;
varying float land;
const vec4 REGIONS[16] = {
    vec4(52,46,275,297),vec4(369,53,584,297),vec4(659,66,895,297),vec4(974,57,1213,310),
    vec4(52,372,286,611),vec4(357,352,599,618),vec4(662,352,901,609),vec4(971,346,1213,612),
    vec4(41,659,287,892),vec4(370,676,555,869),vec4(664,676,892,883),vec4(971,673,1216,892),
    vec4(36,988,294,1171),vec4(344,1001,605,1179),vec4(658,942,890,1205),vec4(957,951,1233,1199)
};
void vertex() {
    vec3 anchor=MODEL_MATRIX[3].xyz;
    vec3 side=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 eye=CAMERA_POSITION_WORLD-anchor;
    float size=length(MODEL_MATRIX[0].xyz);
    float t=clamp(INSTANCE_CUSTOM.y/max(INSTANCE_CUSTOM.w,0.01),0.0,1.0);
    vec2 p=VERTEX.xy;
    float angle=INSTANCE_CUSTOM.x;
    float tile=INSTANCE_CUSTOM.z;
    opacity=fade;
    shadow=0.0;
    land=0.0;
    vec3 point=anchor;
    if (layer==4) {
        tile=12.0;
        point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    } else {
        if (layer==0 || layer==3) {
            float h=INSTANCE_CUSTOM.w;
            opacity*=1.0-smoothstep(0.873,1.0,INSTANCE_CUSTOM.y);
            bool hard=tile<3.0||tile==7.0;
            float radius=size*(hard?0.33:0.24);
            land=1.0-smoothstep(0.0,0.12,max(0.0,h-radius));
            if (layer==3) {
                anchor.y+=0.011-h;
                side=vec3(1.0,0.0,0.0);
                up=vec3(0.0,0.0,-1.0);
                shadow=1.0-smoothstep(0.0,1.35,h);
                p*=vec2(1.72,1.21);
                angle=tile*2.39;
                tile=13.0;
            } else {
                p.y*=mix(1.0,hard?0.76:0.56,land);
                vec3 floor_eye=vec3(eye.x,0.0,eye.z);
                if (length(floor_eye)>0.001) {
                    vec3 ground_side=normalize(cross(vec3(0.0,1.0,0.0),floor_eye));
                    side=normalize(mix(side,ground_side,land));
                    up=normalize(mix(up,vec3(0.0,1.0,0.0),land*0.45));
                }
                opacity*=smoothstep(0.24,0.48,length(eye));
            }
        } else {
            if (layer==2) {
                tile=15.0;
                p*=1.0+t;
                opacity*=0.56*(1.0-t);
            } else {
                tile=8.0+floor(clamp(tile*3.0,0.0,2.99));
                vec3 velocity=MODEL_MATRIX[1].xyz;
                vec2 flow=vec2(dot(velocity,side),dot(velocity,up));
                if (length(flow)>0.001) {angle=atan(flow.y,flow.x)+2.35619;}
                opacity*=1.0-smoothstep(0.55,1.0,t);
            }
            opacity*=smoothstep(0.27,0.52,length(eye));
        }
        vec2 q=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*p;
        point=anchor+(side*q.x+up*q.y)*size;
    }
    crop=REGIONS[clamp(int(tile+0.5),0,15)]/vec4(1261.0,1247.0,1261.0,1247.0);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.0);
}
void fragment() {
    float resolution=(layer==1 || layer==2)?42.0:96.0;
    vec2 sample_uv=clamp((floor(UV*resolution)+0.5)/resolution,vec2(0.002),vec2(0.998));
    vec4 paint=texture(remains,mix(crop.xy,crop.zw,sample_uv));
    vec3 ink=paint.rgb*gain;
    float a=paint.a;
    if (layer==0) {a=smoothstep(0.30,0.42,a);}
    if (layer==3) {
        vec2 q=2.0*UV-1.0;
        float contact=shadow*pow(max(0.0,1.0-dot(q,q)),2.0);
        ink=mix(vec3(0.003,0.0,0.002),ink,a*land);
        a=max(contact*0.82,a*land*0.85);
    }
    if (a*opacity<0.012) {discard;}
    ALBEDO=ink;
    ALPHA=a*opacity;
}
