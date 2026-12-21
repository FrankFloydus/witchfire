shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://game/environments/catacombs/lighting/SHD_Lighting_Choir.gdshaderinc"

uniform sampler2D atlas : filter_nearest_mipmap, repeat_enable;
uniform sampler2D detail : filter_nearest_mipmap, repeat_enable;
uniform sampler2D orm_map : filter_nearest_mipmap, repeat_enable;
uniform float relief : hint_range(0., 2.) = 1.;
uniform float reflectivity : hint_range(0., 2.) = 1.;
uniform float dampness : hint_range(0., 1.) = 1.;
uniform vec2 uv_scale = vec2(1.);
varying vec3 n_world;
varying float pigment;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	n_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	pigment = COLOR.r;
}
vec3 painted(sampler2D source, vec2 st) {
	return use_point ? textureLod(source,st,0.).rgb : texture(source,st).rgb;
}
void fragment() {
	vec2 st = UV * uv_scale;
	vec3 a = painted(atlas,st);
	vec3 b = painted(detail,st) * 2. - 1.;
	vec3 s = painted(orm_map,st);
	// glTF stores 1-v. WebGL screen derivatives run bottom to top.
	vec3 dx = dFdx(pos), dy = -dFdy(pos);
	vec2 tx = dFdx(st) * vec2(1.,-1.), ty = dFdy(st) * vec2(-1.,1.);
	vec3 p = cross(dy,n_world), q = cross(n_world,dx);
	vec3 t = p*tx.x+q*ty.x, bt = p*tx.y+q*ty.y;
	float m = inversesqrt(max(1.e-14,max(dot(t,t),dot(bt,bt))));
	vec3 n = normalize(b.z*n_world + m*(b.x*t+b.y*bt)*relief);
	float edge = mix(.70,1.,smoothstep(0.,.55,pos.y))+max(0.,n.y)*.25;
	float grain = .95+.045*sin(pos.z*1.8+pos.x*2.7+pos.y*1.73);
	float wet = smoothstep(.35,.91,.51+.24*sin(pos.z*3.7+pos.x*1.2)+.18*sin(pos.x*5.-pos.z*2.))*step(pos.y,.01)*dampness;
	float shine = .032+.07*(1.-s.g)+.042*s.b+.19*wet;
	vec3 col = illuminate(a*grain*pigment*s.r*edge*(1.-wet*.23), n, shine*reflectivity,16.+29.*s.g,1.,CAMERA_POSITION_WORLD);
	ALBEDO = choir_output(haze(col, CAMERA_POSITION_WORLD));
}
