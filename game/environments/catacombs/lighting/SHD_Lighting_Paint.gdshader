shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://game/environments/catacombs/lighting/SHD_Lighting_Choir.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap,repeat_disable;
uniform vec4 region = vec4(0.,0.,1.,1.);
uniform vec2 span = vec2(1.);
uniform float emission : hint_range(0.,1.) = 0.;
varying vec3 surface;
varying vec2 world_span;
void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	world_span = span * vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
}
void fragment(){
	vec2 blocks = max(vec2(1.),floor(world_span*112.+.5));
	vec2 st = classic ? (floor(UV*blocks)+.5)/blocks : UV;
	vec2 uv = region.xy+st*region.zw;
	vec2 source = vec2(textureSize(atlas,0))*region.zw;
	vec2 fp = max(fwidth(UV),1./blocks)*source;
	float mip = max(0.,floor(log2(max(fp.x,fp.y))+.18));
	vec2 size = vec2(textureSize(atlas,0));
	bool sharp = use_point || classic || max(length(dFdx(UV)*source),length(dFdy(UV)*source)) <= 1.;
	int level = int(clamp((use_point || !classic) ? 0. : mip,0.,floor(log2(max(size.x,size.y)))));
	ivec2 dims = textureSize(atlas,level);
	vec4 a = sharp ? texelFetch(atlas,clamp(ivec2(uv*vec2(dims)),ivec2(0),dims-1),level) : texture(atlas,uv);
	if(a.a<.36) discard;
	vec3 col = illuminate(a.rgb,surface,.038,20.,1.,CAMERA_POSITION_WORLD)+emission*a.rgb;
	if(classic){
		float luma=dot(col,vec3(.27,.60,.13));
		col += .52*(floor(luma*18.+.5)/18.-luma);
	}
	ALBEDO=choir_output(haze(col,CAMERA_POSITION_WORLD));
}
