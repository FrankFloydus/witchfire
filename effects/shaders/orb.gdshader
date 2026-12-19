shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;

// The card follows a stationary local particle. The rear (+Z) axis projected
// into the view plane sets the length and direction of the painted flame.
uniform sampler2D flame_sheet : filter_nearest, repeat_disable;
uniform vec3 cold = vec3(0.44, 0.033, 0.98);
uniform vec3 hot = vec3(0.81, 0.106, 1.0);
uniform float radius : hint_range(0.02,0.5) = 0.105;
uniform float plume_length : hint_range(0.0,6.0) = 3.65;
uniform float turn_rate = 2.35;
varying vec2 point_xy;
varying vec2 wake;

void vertex() {
    vec3 center = MODEL_MATRIX[3].xyz;
    vec3 axis = normalize(MODEL_MATRIX[2].xyz);
    vec3 right = INV_VIEW_MATRIX[0].xyz;
    vec3 up = INV_VIEW_MATRIX[1].xyz;
    vec3 to_camera = normalize(CAMERA_POSITION_WORLD - center);
    vec3 trailing = axis - to_camera * dot(axis, to_camera);
    wake = vec2(dot(trailing, right), dot(trailing, up)) * plume_length;
    point_xy = (UV - 0.5) * vec2(1.0,-1.0) * (4.4 + abs(wake)) + wake * 0.5;
    float world_radius = radius * length(MODEL_MATRIX[0].xyz);
    float size = min(world_radius, distance(center, CAMERA_POSITION_WORLD) * 0.226);
    vec3 pos = center + (point_xy.x * right + point_xy.y * up) * size;
    POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos,1.0);
}
float hash2(vec2 xy) {
    vec3 k = fract(vec3(xy.xyx) * vec3(0.1031,0.103,0.0973));
    k += dot(k,k.yzx+33.33);
    return fract((k.x+k.y)*k.z);
}
float grain(vec2 xy) {
    vec2 g = floor(xy);
    vec2 t = fract(xy);
    t = t*t*(3.0-2.0*t);
    return mix(mix(hash2(g),hash2(g+vec2(1.0,0.0)),t.x),
               mix(hash2(g+vec2(0.0,1.0)),hash2(g+1.0),t.x),t.y);
}
float flame(vec2 p,float tick) {
    if (abs(p.x)>0.5 || p.y<0.0 || p.y>1.0) {return 0.0;}
    float f = mod(floor(tick),8.0);
    vec2 tile = vec2(mod(f,4.0),floor(f*0.25));
    vec4 ink = texture(flame_sheet,(tile+vec2(0.5+p.x,0.916-0.91*p.y))/vec2(4.0,2.0));
    return ink.a*(0.16+0.84*ink.g)*smoothstep(0.0,0.07,p.y)
        *(1.0-smoothstep(0.42,0.5,abs(p.x)))*(1.0-smoothstep(0.90,1.0,p.y));
}
void fragment() {
    vec2 p = (floor(point_xy*33.0)+0.5)/33.0;
    float r = length(p);
    float t = floor(TIME*30.0)/30.0*turn_rate;
    float length_xy = length(wake);
    vec3 col = vec3(0.0);
    if (length_xy>0.04) {
        vec2 dir = wake/length_xy;
        vec2 q = vec2(dot(p,vec2(dir.y,-dir.x)),dot(p,dir)/length_xy);
        if (q.y>0.0 && q.y<1.0) {
            q.x += q.y * 0.17 * sin(19.0*q.y-t*6.0);
            float ink = flame(q*vec2(0.35,1.0),TIME*19.0);
            vec3 tint = mix(cold,hot,smoothstep(-0.45,0.45,q.x));
            col += ink*(1.4*tint+ink*0.46)+max(0.0,1.0-abs(q.x))*0.39*tint*(1.0-smoothstep(0.0,0.93,q.y));
        }
    }
    if (r<2.2) {
        float z = sqrt(max(0.0,1.0-r*r*0.85));
        float a = 2.05*z-t*0.63;
        vec2 q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p*(3.7-z);
        float v = grain(q+vec2(t*0.67,0.0));
        float g = grain(q*2.7+vec2(v*2.0,t));
        float silk = grain(q*6.4+g*3.0-t);
        float cloud = 0.56*v + 0.31*g + 0.13*silk;
        vec3 hue = mix(cold,hot,smoothstep(-0.4,0.4,p.x+cloud-0.48+0.33*sin(p.y*4.0+t)));
        float edge = r-0.94+0.23*(cloud-0.5);
        float rim = 0.004/(0.004+edge*edge);
        float core = 0.039/(0.012+r*r)*(0.77+0.41*g);
        float disc = 1.0-smoothstep(0.84,1.0,r+0.22*(cloud-0.5));
        float veins = 1.0-smoothstep(0.003,0.069,abs(cloud-0.57));
        float ribbons = 1.0-smoothstep(0.0,0.113,abs(silk*0.25+0.75*g-0.5));
        float energy = core+rim*(0.24+0.88*g)+disc*(veins*0.68+0.27*ribbons+0.52*cloud*cloud);
        float polar = (atan(p.y,p.x)+t*0.32)*1.27324+0.26*g;
        float crest = flame(vec2(fract(polar+0.55*r)-0.5,(r-0.72)*1.05),TIME*17.0);
        vec2 axis = abs(mat2(vec2(0.976,0.218),vec2(-0.218,0.976))*p);
        float glint = exp(-6.0*axis.x-72.0*axis.y)+exp(-15.0*axis.y-69.0*axis.x);
        col = vec3(0.5*glint) + col*(1.0-disc)+(1.0-smoothstep(1.0,2.15,r))*
            (hue*(energy+0.128+crest*1.24)+energy*energy*0.20+vec3(0.039,0.017,0.089)*disc);
    }
    if (max(max(col.x,col.y),col.z)<0.009) {discard;}
    ALBEDO = OUTPUT_IS_SRGB ? col : pow(min(col,vec3(1.9)),vec3(2.2));
    ALPHA = 1.0;
}
