shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color = vec3(1.0,0.42,0.11);
instance uniform float phase = 0.;
uniform float strength = 0.62;

void vertex(){
 vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 MODELVIEW_MATRIX=VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz*s.x,0.0),
  vec4(INV_VIEW_MATRIX[1].xyz*s.y,0.0),vec4(INV_VIEW_MATRIX[2].xyz*s.z,0.0),MODEL_MATRIX[3]);
}

void fragment(){
 float d=distance(UV,vec2(.5))*2.0;
 float fade=smoothstep(.03,.58,length(VERTEX));
 ALBEDO=tint;
 ALPHA=pow(max(0.,1.-d),3.7)*strength*.76*fade*(1.+.046*sin(TIME*21.+phase));
}
