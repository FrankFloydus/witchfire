shader_type particles;
render_mode disable_force, disable_velocity;

// Stationary emitter, Y up. Local floor is one meter below the chest.
// CUSTOM packs angle, life fraction, atlas index and height over the floor.
uniform float floor_drop = 1.0;
uniform float launch_scale = 1.0;
uniform float gravity = 12.8;
uniform float bounce = 0.34;
uniform float slide = 0.53;
float roll(float x) { return fract(sin(x*71.37+3.156)*4125.3623); }

void start() {
    float i=float(INDEX);
    float seed=float(RANDOM_SEED%4096u)+i*13.7;
    float t=i<8.0 ? i : (i<10.0 ? 11.0 : (i<11.0 ? 7.0 : 6.0));
    float size=(i<4.0?0.395:(t==5.0?0.48:(t==11.0?0.245:0.33)))*mix(0.84,1.12,roll(seed+1.0));
    float a=seed-i*13.7+2.4*i+roll(seed+5.0)*0.56;
    float h=i<2.0 ? 0.76-i*0.22 : mix(-0.41,0.44,roll(seed+2.0));
    float r=i==5.0 ? 0.84 : mix(1.48,3.8,roll(seed+3.0));
    TRANSFORM=mat4(vec4(size,0.0,0.0,0.0),vec4(0.0,size,0.0,0.0),vec4(0.0,0.0,size,0.0),vec4(0.0,0.0,0.0,1.0));
    TRANSFORM[3].xyz=vec3(0.17*cos(a),h,0.17*sin(a));
    VELOCITY=vec3(r*cos(a),mix(1.02,4.76,roll(seed+4.0)),r*sin(a)-0.58)*launch_scale;
    COLOR=vec4((roll(seed+11.0)*5.0+4.0)*(mod(i,2.0)>0.5?1.0:-1.0),0.0,0.0,1.0);
    CUSTOM=vec4(roll(seed+7.0)-0.5,0.0,t,h+floor_drop);
}
void process() {
    CUSTOM.y+=DELTA/LIFETIME;
    float size=length(TRANSFORM[0].xyz);
    bool armour=CUSTOM.z<3.0||CUSTOM.z==7.0;
    float radius=size*(armour?0.33:0.24);
    if (COLOR.g<1.5) {
        VELOCITY.y-=gravity*DELTA;
        TRANSFORM[3].xyz+=VELOCITY*DELTA;
        CUSTOM.x+=COLOR.r*DELTA;
        if (TRANSFORM[3].y<=radius-floor_drop) {
            TRANSFORM[3].y=radius-floor_drop;
            if (armour && COLOR.g<0.5 && VELOCITY.y < -1.6) {
                VELOCITY.y*=-bounce;
                VELOCITY.xz*=slide;
                COLOR.g=1.0;
                COLOR.r*=-0.55;
            } else {
                COLOR.g=2.0;
                VELOCITY=vec3(0.0);
                CUSTOM.x=0.0;
            }
        }
    }
    CUSTOM.w=TRANSFORM[3].y+floor_drop;
    if (CUSTOM.y>=1.0) {ACTIVE=false;}
}
