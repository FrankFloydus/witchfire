// A brush of afterfire stays on the struck face while the plume lifts.
// The impact's local +Z is the actual collision normal.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
uniform vec3 primary = vec3(.44,.033,.98);
uniform vec3 secondary = vec3(.81,.106,1.);
uniform float age : hint_range(0,1,.001) = 0.;

uniform vec2 brush = vec2(0.,1.);
uniform vec4 rim_plane = vec4(0.);

void vertex() {
    vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    if(dot(rim_plane.xyz,rim_plane.xyz)>.5) {
        vec3 n=normalize(MODEL_MATRIX[2].xyz);
        // Turn any overhang onto the second face, following the joint.
        float d=dot(rim_plane,vec4(pos,1.))-.018;
        float shift=max(0.,-d)/max(.1,1.+dot(n,rim_plane.xyz));
        pos+=(n+rim_plane.xyz)*shift;
    }
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}

void fragment() {
    if(age>.995) discard;
    vec2 p=UV*2.-1.;
    float c=cos(brush.x),s=sin(brush.x);
    vec2 swept=mat2(vec2(c,s),vec2(-s,c))*vec2(p.x*brush.y,p.y);
    vec2 uv=vec2(1.,1.)+clamp(swept*.43+vec2(.47,.55),.012,.988);
    vec4 curls=texture(surge,uv/vec2(4.,3.));
    float crackle=curls.g*curls.a;
    float r=length(p)+.113*(crackle-.36)+.039*sin(p.x*21.+5.*p.y);
    float wave=.105+.72*(1.-pow(1.-age,6.));
    float ridge=1.-smoothstep(.017,.13,abs(r-wave));
    float pock=1.-smoothstep(.23,.66,r+.22*crackle);
    float light=1.-smoothstep(.07,.53,age);
    float edge=ridge*smoothstep(.07,.59,crackle)*light;
    float scorch=pock*(1.-smoothstep(.35,1.,age));
    float core=exp(-dot(p,p)*9.)*light;
    vec3 hue=mix(primary,secondary,smoothstep(-.24,.23,p.x+.32*crackle-.16));
    float brightness=min(1.,edge*1.35+core);
    vec3 color=mix(vec3(.026,.015,.037)+hue*(.11+.27*crackle),hue*1.31+vec3(.17),brightness);
    float a=clamp(.68*scorch+brightness,.0,1.)*(1.-smoothstep(.86,1.,length(p)));
    if(a<.009) discard;
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
    ALPHA=a;
}
