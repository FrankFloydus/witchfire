// Eight individual shards. Each gets one shape and one tint at emission.
// Preserve their uneven silhouettes even as the embers turn and shrink.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D chips : filter_linear_mipmap, repeat_disable;
uniform vec3 primary = vec3(.44,.033,.98);
uniform vec3 secondary = vec3(.81,.106,1.);
varying float phase;
varying float flake;
varying float seed;

void vertex() {
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    vec3 velocity=MODEL_MATRIX[1].xyz;
    vec2 dir=vec2(dot(velocity,right),dot(velocity,up));
    float weight=length(velocity);
    phase=clamp(INSTANCE_CUSTOM.y/max(INSTANCE_CUSTOM.w,.01),0.,1.);
    seed=fract(INSTANCE_CUSTOM.z);
    flake=floor(seed*8.);
    float a=length(dir)>.001?atan(dir.x,dir.y):0.;
    a+=.61+(seed-.5)*(.86+phase*4.);
    vec2 flight=vec2(sin(a),cos(a));
    vec2 crosswind=vec2(flight.y,-flight.x);
    float tumble=abs(cos(phase*7.+seed*6.28));
    vec2 xy=flight*VERTEX.y+crosswind*VERTEX.x*(.52+.48*tumble);
    vec3 pos=MODEL_MATRIX[3].xyz+(right*xy.x+up*xy.y)*weight*(1.-phase*.69);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
}

void fragment() {
    vec2 tile=vec2(mod(flake,4.),floor(flake*.25));
    vec4 chip=texture(chips,(tile+mix(vec2(.012),vec2(.988),UV))/vec2(4.,2.));
    float inside=1.-smoothstep(.46,.498,abs(UV.y-.5));
    float alpha=chip.a*inside*(1.-smoothstep(.56,1.,phase));
    if(alpha<.015) discard;
    vec3 tint=mix(primary,secondary,step(.5,fract(seed*9.7)));
    float value=smoothstep(.12,.95,chip.g);
    vec3 col=tint*(.27+value*1.43)+vec3(.53)*pow(value,4.);
    col*=1.-.56*phase;
    ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
    ALPHA=alpha;
}
