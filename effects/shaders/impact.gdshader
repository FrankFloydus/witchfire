// Two offset rolls of fire share the painted contact point. At a floor or
// corner the vertices on the far side fold back onto the struck surfaces.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
uniform vec3 primary = vec3(.44,.033,.98);
uniform vec3 secondary = vec3(.81,.106,1.);
uniform float cell : hint_range(0,11,.01) = 0.;
uniform float fade : hint_range(0,1) = 1.;
uniform float curl : hint_range(-1,1) = .15;
// Second plane from the spellbook, in world coordinates.
uniform vec4 rim_plane = vec4(0.);
uniform vec2 brush = vec2(0.,1.);
varying float flip;
varying float tilt;

vec3 bend(vec3 n,vec3 eye,float d) {
    float shift=.5*(sqrt(d*d+.009)-d);
    return (n+eye)*shift/(1.+max(0.,dot(n,eye)));
}

void vertex() {
    vec3 anchor=MODEL_MATRIX[3].xyz;
    vec3 n=normalize(MODEL_MATRIX[2].xyz);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-anchor);
    float seed=fract(dot(anchor,vec3(3.19,7.23,1.51)));
    flip=brush.y;
    tilt=brush.x+curl+.25*(seed-.5);
    float diameter=min(length(MODEL_MATRIX[0].xyz),1.25*distance(anchor,CAMERA_POSITION_WORLD));
    vec3 delta=(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*diameter;
    delta+=bend(n,eye,dot(delta,n))+.006*n;
    if(n.y<-.9 && anchor.y>3.) {
        delta+=n*min(.145,.63*dot(delta,delta));
    }
    if(dot(rim_plane.xyz,rim_plane.xyz)>.5) {
        delta+=bend(rim_plane.xyz,eye,dot(rim_plane,vec4(anchor+delta,1.)));
    }
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(anchor+delta,1.);
}

mat2 turn(float a) {
    return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

// Premultiply luminance before the crossfade to avoid dark fringes.
// Pin the bright root to the contact while the plume peels away.
vec2 frame(vec2 p,float k) {
    vec2 grid=vec2(4.,3.);
    vec2 root=vec2(mix(.415,.31,smoothstep(0.,2.,k)),.65);
    vec2 uv=p+root;
    float edge=max(abs(uv.x-.5),abs(uv.y-.5));
    vec2 tile=vec2(mod(k,4.),floor(k/4.));
    vec4 ink=texture(surge,(tile+clamp(uv,.012,.988))/grid);
    float a=ink.a*(1.-smoothstep(.45,.495,edge));
    return vec2(ink.g*a,a);
}

vec2 roll(vec2 p,float k) {
    return mix(frame(p,floor(k)),frame(p,min(11.,floor(k)+1.)),smoothstep(.06,.94,fract(k)));
}

void fragment() {
    if(fade<.003) discard;
    vec2 p=UV-.5;
    float age=cell/11.;
    vec2 q=vec2(p.x*flip,p.y+age*age*.074);
    vec2 a=roll(turn(tilt-.25*age)*q*vec2(1.48,1.27),cell);
    vec2 b=roll(turn(-.57-.37*age-.55*tilt)*vec2(-q.x,q.y)*vec2(1.72,1.69),max(0.,cell-.54));
    float opacity=a.y+(1.-a.y)*b.y*.86;
    float value=max(a.x,b.x*.90)/max(.001,opacity);
    float vitality=1.-smoothstep(3.1,9.3,cell);
    float split=smoothstep(-.115,.11,p.x+.06*(a.y-b.y)+.034*sin(p.y*18.-cell*.8));
    vec3 hue=mix(primary,secondary,split);
    float hot=smoothstep(.45,.89,value);
    float ink=floor(7.*value+.5)/7.;
    vec3 ash=vec3(.039,.032,.069)+hue*(.045+.25*ink);
    vec3 flame=hue*(.13+.48*ink+hot*.67)+vec3(.050,.018,.059)*ink;
    vec3 col=mix(ash,flame,vitality);
    float flash=exp(-dot(p,p)*100.)*(1.-smoothstep(.0,4.9,cell));
    col+=mix(hue,vec3(1.),.78)*(1.11*flash+.67*smoothstep(.91,1.,value)*vitality);
    opacity=max(opacity,flash);
    float trim=1.-smoothstep(.435,.496,max(abs(p.x),abs(p.y)));
    float alpha=opacity*fade*trim;
    if(alpha<.007) discard;
    ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
    ALPHA=alpha;
}
