shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.12,0.52,0.64);
void fragment(){
 float d=length(UV*2.-1.);
 ALBEDO=tint;
 ALPHA=pow(max(0.,1.-d),2.2)*(.72+.11*sin(TIME*1.52+UV.y*5.));
}
