shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://game/environments/catacombs/lighting/SHD_Lighting_Choir.gdshaderinc"

uniform sampler2D patina : filter_nearest_mipmap, repeat_enable;
varying vec3 surface;
varying vec3 local;
void vertex() {
	local = VERTEX;
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	surface = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 st = UV;
	float wear = (use_point ? textureLod(patina,st,0.) : texture(patina,st)).g;
	vec3 dye = COLOR.rgb;
	if (COLOR.a < .5) {
		vec2 p = local.xy - vec2(0.,1.35);
		float radius = length(p) + (wear-.25)*.033;
		float grain = fract((p.x+.032)*16.);
		bool chalk = (radius > .055 && radius < .107) || (radius > .157 && radius < .204);
		dye = chalk ? vec3(1.,.92,.723) : vec3(.87,.094,.084);
		if (grain < .057 || wear < .14) dye = vec3(.29,.146,.094);
	} else if (COLOR.a < .8) {
		float grain = sin(st.x*156. + sin(st.y*7.) + wear*6. + sin(st.x*68.)*1.6);
		dye *= .91 + grain*.16;
	}
	float thread = sin(280.*st.x+wear*3.)*sin(265.*st.y);
	dye *= clamp(.482 + wear*1.95 + thread*.093, .37,1.27);
	// Leave room for both the nearby torch and spell impacts.
	vec3 col = illuminate(dye * .57, normalize(surface), .024, 19., 1., CAMERA_POSITION_WORLD);
	if (classic) {
		float luma = dot(col,vec3(.27,.60,.13));
		col += .52*(floor(luma*18.+.5)/18.-luma);
	}
	ALBEDO = choir_output(haze(col, CAMERA_POSITION_WORLD));
}
