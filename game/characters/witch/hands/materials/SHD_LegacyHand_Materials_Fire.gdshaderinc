// Eight painted frames. Local +Y points up from the base of the flame.
uniform sampler2D fire : filter_linear_mipmap, repeat_disable;

float flame(vec2 p, float frame) {
    if (abs(p.x) > .5 || p.y < -.06 || p.y > 1.) {
        return 0.;
    }
    float k = mod(floor(frame), 8.);
    vec2 cell = vec2(mod(k, 4.), floor(k * .25));
    vec2 uv = cell + vec2(.5 + p.x, .916 - p.y * .91);
    vec4 ink = texture(fire, uv * vec2(.25, .5));
    return ink.a * (.16 + .84 * ink.g) * smoothstep(-.06,.07,p.y)
        * (1.-smoothstep(.42,.5,abs(p.x))) * (1.-smoothstep(.90,1.,p.y));
}
