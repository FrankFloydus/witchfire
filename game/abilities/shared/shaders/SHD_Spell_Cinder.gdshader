shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 ember=vec3(0.58,0.13,1.0);
uniform vec3 edge=vec3(0.84,0.3,1.0);
uniform float stretch : hint_range(0,5) = 1.25;
varying float phase;
varying float fleck;

void vertex() {
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 v=MODEL_MATRIX[1].xyz;
    vec2 d=vec2(dot(v,right),dot(v,up));
    float size=length(v);
    float projected=length(d)/max(size,0.001);
    vec2 dir=length(d)>0.0001 ? normalize(d) : vec2(0.0,1.0);
    phase=clamp(INSTANCE_CUSTOM.y/max(INSTANCE_CUSTOM.w,0.01),0.0,1.0);
    fleck=step(0.5,fract(INSTANCE_CUSTOM.z));
    vec2 xy=(dir*VERTEX.y*(1.0+stretch*projected)+vec2(dir.y,-dir.x)*VERTEX.x)*size;
    vec3 pos=MODEL_MATRIX[3].xyz+(right*xy.x+up*xy.y)*(1.0-0.67*phase);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.0);
}
void fragment() {
    vec2 p=abs(UV*2.0-1.0);
    float glow=max(0.0,1.0-p.x-p.y);
    if (glow<0.01) {discard;}
    vec3 tint=mix(ember,edge,fleck);
    vec3 col=mix(tint,vec3(1.0),glow*glow*0.6)*(0.8+1.6*glow);
    ALBEDO=OUTPUT_IS_SRGB ? col : pow(col,vec3(2.2));
    ALPHA=(1.0-phase*phase)*smoothstep(0.0,0.35,glow);
}
