shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float density : hint_range(0., 1.) = 0.84;
void fragment() {
	ALBEDO = vec3(0.001);
	ALPHA = density * pow(max(0.,1.0 - length(UV * 2.0 - 1.0)),2.6);
}
