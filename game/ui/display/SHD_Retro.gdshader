shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://game/ui/display/SHD_Sight.gdshaderinc"
uniform sampler2D scene_color : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform bool retro = false;
// Zero disables sights. A positive pitch scales pixel art, a negative one
// supplies the diameter of a vector master in physical screen pixels.
uniform float sight_pitch = 0.;
uniform sampler2D sight_ink : source_color, filter_linear_mipmap, repeat_disable;
uniform bool sight_target = false;
uniform float pixels : hint_range(1.0,10.0,1.0) = 2.;
uniform float levels : hint_range(2.,32.,1.) = 20.;
uniform float dither : hint_range(0.,1.) = 0.24;
uniform float trauma : hint_range(0.,1.) = 0.;
uniform float vignette : hint_range(0.,1.) = 0.48;
const float BAYER[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
// The prototype renders highlight falloff at one fourth the resolution.
// Mip 2 is used only for the glow. The source ink stays pixel exact.
uniform float bloom : hint_range(0.,1.) = 1.;
vec3 glare(vec2 uv) {
	vec3 a = textureLod(scene_color,uv,2.0).rgb;
	return a*smoothstep(.62,1.,max(max(a.r,a.g),a.b));
}

void fragment() {
	vec2 size = vec2(textureSize(scene_color, 0));
	float block = retro ? pixels : 1.;
	vec2 cell = floor(vec2(SCREEN_UV.x,1.-SCREEN_UV.y)*size/block);
	ivec2 px = ivec2(min(floor((cell+.5)*block),size-1.));
	px.y = int(size.y)-1-px.y;
	vec2 uv = (vec2(px)+.5)/size;
	vec3 ink = texelFetch(scene_color,px,0).rgb;
	vec3 halo = glare(uv)*.20;
	for (int i=0; i<8; i++) {
		float a = float(i)*.785398;
		vec2 step_uv = vec2(cos(a),sin(a))/size;
		halo += glare(uv+step_uv*5.)*.058 + glare(uv+step_uv*13.)*.039;
	}
	// Composite once at the output resolution. The room's larger Retro
	// cells cannot remove thin strokes or move the center of aim.
	if (sight_pitch != 0.) {
		bool vector_art = sight_pitch < 0.;
		float samples = float(textureSize(sight_ink,0).x);
		float side = vector_art ? -sight_pitch : samples*sight_pitch;
		vec2 offset = floor(SCREEN_UV*size) - floor(size*.5) + .5;
		float radius = max(abs(offset.x),abs(offset.y));
		if (radius < side*.5) {
			float pitch = vector_art ? max(1.,floor(side/24.)) : sight_pitch;
			vec2 local = offset;
			vec4 mark;
			if (vector_art) {
				float lod = max(0.,log2(samples/side)-.55);
				mark = textureLod(sight_ink,local/side+.5,lod);
			} else {
				local = (floor(offset/pitch)+.5)*pitch;
				mark = texelFetch(sight_ink,ivec2(floor(offset/pitch)+samples*.5),0);
			}
			vec3 room = textureLod(scene_color,.5+local/size,3.).rgb;
			mark = sight_material(mark,local/side+.5,room,ink,radius/pitch,vector_art,sight_target);
			// Place the point on an exact palette step at very low depths.
			// Maximum dither can otherwise erase one corner of the dot.
			if (retro && levels < 5. && radius < 2.*pitch) {
				vec3 pin = sight_target ? vec3(1.,.4,0.) : vec3(1.);
				pin = round(pin*(levels-1.))/(levels-1.);
				mark = vec4(radius < pitch ? pin : vec3(0.),1.);
			}
			ink = mix(ink,mark.rgb,mark.a);
			halo *= 1.-mark.a;
		}
	}
	float edge = smoothstep(.18,.78,length(uv-.5));
	ink = (ink+halo*bloom*(retro?.28:.42))*(1.-edge*vignette);
	ink += vec3(.68,.012,.023)*trauma*(.23+edge*.96);
	ink = clamp(ink,0.,1.);
	if (retro) {
		ivec2 pos = ivec2(mod(cell,4.0));
		float threshold = (BAYER[pos.x + 4 * pos.y] - 7.5) / 16.0;
		ink = floor(round(ink*255.)*(levels-1.)/255.+.5+dither*threshold)/(levels-1.);
	}
	COLOR = vec4(ink,1.);
}
