shader_type canvas_item;
render_mode unshaded;
#include "res://presentation/sight.gdshaderinc"
uniform bool targeting = false;

// Full resolution. The pixel version is composited by the Retro pass.
void fragment() {
	vec4 paint = texture(TEXTURE, UV, -.55);
	if (targeting) {
		paint.rgb = sight_on_target(paint.rgb, length(UV-.5) < .053);
	}
	COLOR = paint;
}
