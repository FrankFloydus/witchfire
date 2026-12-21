shader_type spatial;
render_mode unshaded, cull_disabled;

// Coordinates and hinge radii match wearable_head() in finger_projection.
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 span = vec2(0.91891892, 1.83783784);
uniform vec2 extent = vec2(0.671, 1.0);
uniform float rigid = 1.0;
uniform float sign_x = 1.0;
uniform float roll = 0.0;
uniform float thickness = 0.0;
varying float facing;

void vertex() {
    float x = VERTEX.x * span.x;
    float hinge = 0.5 * span.x * rigid;
    float tail = x - clamp(x,-hinge,hinge);
    float radius = x * roll > 0.0 ? 0.68 : 1.15;
    float theta = rigid < 1.0 ? tail / radius : 0.0;
    if (rigid < 1.0) {
        VERTEX.x = x - tail + radius*sin(theta);
        VERTEX.z = radius*(cos(theta)-1.0);
    } else {
        VERTEX.x = x;
    }
    VERTEX.y *= span.y;
    VERTEX.z -= thickness;
    facing = cos(roll+theta);
    UV = vec2(sign_x*x/span.x,-VERTEX.y/span.y)*extent +
        vec2(.5, rigid < 1.0 ? .508 : .5);
}

void fragment() {
    vec4 motif = texture(ink,UV,-.55);
    if (facing <= 0.0 || motif.a < .41 || any(lessThan(UV,vec2(0.))) || any(greaterThan(UV,vec2(1.)))) discard;
    vec3 surface = motif.rgb*(.55+.45*smoothstep(.04,.62,facing));
    if (thickness > .0) surface = vec3(.068,.046,.054) + motif.rgb*.19;
    ALBEDO = surface;
}
