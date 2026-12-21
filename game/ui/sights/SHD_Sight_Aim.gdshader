shader_type canvas_item;
render_mode unshaded;
#include "res://game/ui/display/SHD_Sight.gdshaderinc"
uniform bool targeting = false;
uniform float sight_pitch = 0.;

// The book shows the same protected pin and border as the dungeon, over dark ink.
void fragment() {
	vec4 paint;
	if (sight_pitch != 0.) {
		bool vector_art = sight_pitch < 0.;
		float samples = 1./TEXTURE_PIXEL_SIZE.x;
		float side = vector_art ? -sight_pitch : samples*sight_pitch;
		float pitch = vector_art ? max(1.,floor(side/24.)) : sight_pitch;
		// At fractional UI scales a Control can start on a half pixel.
		// Resolve exact texel boundaries consistently on both sides of the pin.
		vec2 pixel = floor(UV*side+.001)+.5;
		vec2 uv = pixel/side;
		vec2 local = abs(pixel-.5*side)/pitch;
		paint = textureLod(TEXTURE, uv, max(0.,log2(samples/side)-.55));
		paint = sight_material(paint, uv, vec3(.05), vec3(.05), max(local.x,local.y), vector_art, false);
	} else {
		paint = texture(TEXTURE, UV, -.55);
		if (targeting) {
			paint.rgb = sight_on_target(paint.rgb, length(UV-.5) < .053);
		}
	}
	COLOR = paint;
}
