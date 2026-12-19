shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
instance uniform float phase = 0.;
uniform float speed : hint_range(1.0,24.0) = 11.0;
uniform float energy : hint_range(0.0,5.0) = 1.8;

void vertex(){
 vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 MODELVIEW_MATRIX=VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz*s.x,0.0),
  vec4(INV_VIEW_MATRIX[1].xyz*s.y,0.0),vec4(INV_VIEW_MATRIX[2].xyz*s.z,0.0),MODEL_MATRIX[3]);
}

uniform bool use_point = false;
vec4 sample_atlas(vec2 p) {
 return use_point ? textureLod(atlas,p,0.0) : texture(atlas, p);
}
void fragment(){

 float frame=mod(floor(TIME*(speed+phase*0.5)+phase),8.0);
 vec2 p=vec2(mod(frame,4.0),floor(frame*0.25))*vec2(.25,.5)+vec2(.015,.02)+UV*vec2(.22,.46);
 vec4 tex=sample_atlas(p);
 if(tex.a<.065)discard;
 ALBEDO=tex.rgb*vec3(1.34,1.21,.96)*energy;
 ALPHA=tex.a;
}
