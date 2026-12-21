shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, blend_add, depth_draw_never;
#include "res://game/environments/catacombs/lighting/SHD_Lighting_Choir.gdshaderinc"

uniform vec3 tint;
uniform float forward_offset = 0.06;
instance uniform float brightness = 0.46;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 eye = CAMERA_POSITION_WORLD.xz - center.xz;
	center.xz += eye * forward_offset / max(length(eye), 0.0001);
	vec4 view_center = VIEW_MATRIX * vec4(center, 1.0);
	view_center.xy += VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * view_center;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = choir_output(tint);
	ALPHA = brightness * pow(max(0.0, 1.0 - r), 2.6);
}
