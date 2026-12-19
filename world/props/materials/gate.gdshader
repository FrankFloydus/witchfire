shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 rim : source_color = vec3(.24,1.,.79);
uniform bool use_point = false;
vec4 sample_atlas(vec2 p) {
 return use_point ? textureLod(atlas,p,0.0) : texture(atlas, p);
}
void fragment(){
 vec2 p=vec2(UV.x,1.-UV.y);
 vec2 st=(p-.5)*2.;
 float r=length(vec2(st.x,max(0.,st.y-.32)*1.47));
 if(r>1.) discard;
 vec2 shift=vec2(sin(TIME*1.6+p.y*25.),cos(TIME+p.x*31.))*(.002+.026*pow(r,6.));
 float mist=sin(p.x*11.+p.y*9.+TIME)*sin(p.y*26.-TIME*1.4);
 vec3 col=sample_atlas(UV+shift*vec2(1.,-1.)).rgb;
 col+=rim*(.78+.18*mist)*pow(r,14.);
 col+=vec3(.008,.04,.034)*(.5+.5*mist);
 ALBEDO=col;
}
