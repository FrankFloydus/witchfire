shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D surge : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 mint = vec3(.035, 1., .555);
uniform vec3 violet = vec3(.52, .105, 1.);
uniform float travelled = 0.;
uniform float reach = 18.;
uniform float power = 0.;

void vertex() {
    // At launch the paint fits between the palms. The tips sweep back as it opens.
    VERTEX.y *= mix(.48, 1., smoothstep(0., 2.45, travelled));
    VERTEX.z += VERTEX.x * VERTEX.x * mix(.05, .39, smoothstep(0., 4., travelled));
}

// Carry premultiplied value and coverage between the painted surge cells.
vec2 brush(vec2 p, float cell) {
    // Adjacent fragments can straddle two frames. Derive mip level from
    // brush coordinates alone so an atlas jump never cuts a seam in the lip.
    vec2 grid = vec2(4., 3.);
    vec2 tile = vec2(mod(cell, 4.), floor(cell / 4.));
    vec4 ink = textureGrad(surge, (tile + clamp(p, .012, .988)) / grid, dFdx(p) / grid, dFdy(p) / grid);
    float trim = 1. - smoothstep(.44, .496, max(abs(p.x - .5), abs(p.y - .5)));
    return vec2(ink.g, 1.) * ink.a * trim;
}

vec2 roll(vec2 p, float cell) {
    return mix(brush(p, floor(cell)), brush(p, floor(cell) + 1.), smoothstep(.05, .95, fract(cell)));
}

void fragment() {
    vec2 p = (UV - .5) * vec2(2.24, -2.24);
    float x = abs(p.x);
    float rise = smoothstep(0., 4., travelled);
    float phase = travelled * .73;
    float lift = (.61 + .14 * rise) * x * x + .135 * p.x;
    float wave = .037 * sin(x * 9. - phase + p.x);
    float y = p.y + .39 - lift - wave;
    float cell = 2.55 + 1.55 * rise + .86 * sin(phase + p.x) + 4.4 * smoothstep(reach * .5, reach, travelled);
    vec2 curl = roll(vec2(.12 + .8 * x, .71 - y / (1. + .28 * power)), cell);
    vec2 wake = roll(vec2(1.02 - x, .65 + (y + .18 - .14 * x) * 1.52), cell + .64);

    // A bright lip unites the two rolls. Break the transition with the same
    // pigment as the trailing wisp and leave a clear window above the lip.
    float split = smoothstep(-.105, .11, p.x + .085 * sin(16. * p.y - phase) + .05 * (wake.x - curl.x));
    vec3 hue = mix(mint, violet, split);
    float pigment = max(curl.x, .71 * wake.x);
    float lip = y + .095 * (curl.x - wake.x);
    float edge = 1. - smoothstep(.012, .041 + .054 * pigment, abs(lip));
    float glow = exp(-34. * lip * lip);
    float ink = floor(8. * pigment + .5) / 8.;
    vec3 col = hue * (.16 + 1.09 * ink + .43 * glow);
    col += mix(hue, vec3(1.), .68) * (.75 * edge + .43 * smoothstep(.74, 1., pigment));
    float coverage = max(curl.y, .64 * wake.y);
    float alpha = max(.87 * coverage, edge + .32 * glow);
    alpha *= smoothstep(.10, .38, length(p)) * (1. - smoothstep(.77, 1.065, x));
    alpha *= (1. - smoothstep(.91, 1.11, abs(p.y))) * (1. - smoothstep(reach * (7. / 9.), reach, travelled));
    // Ease the paint into the architecture where the flanks skim a wall.
    float z = textureLod(depth, SCREEN_UV, 0.).r;
    vec4 wall = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.);
    alpha *= smoothstep(0., .45, VERTEX.z - wall.z / wall.w);
    if(alpha < .005) discard;
    ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
    ALPHA = min(1., alpha * (.87 + .13 * power));
}
