// End segments pivot in the same 512-unit coordinates as the hand illustration.
// Fade near each joint and beyond the outline. The nail turns as a rigid unit.
uniform vec4 hinges[5]; // joint xy, unit direction zw
uniform vec4 flexion[5]; // segment length, half-width, cos(-angle)-1, sin(-angle)
uniform bool articulated = false;

vec2 finger_source(vec2 p) {
    if (!articulated || p.y > 354. || p.x < 105.) return p;
    vec2 shift = vec2(0.);
    float best = 0.;
    for (int i = 0; i < 5; i++) {
        vec4 segment = flexion[i];
        if (segment.x < 1.) continue;
        vec4 joint = hinges[i];
        vec2 v = p - joint.xy;
        float along = dot(v, joint.zw);
        float side = abs(dot(v, vec2(-joint.w, joint.z)));
        float weight = smoothstep(0., 18., along)
                     * (1.-smoothstep(segment.x+5., segment.x+19., along))
                     * (1.-smoothstep(segment.y, segment.y+10., side));
        if (weight > best) {
            best = weight;
            shift = (segment.z*v + segment.w*vec2(-v.y,v.x))*weight;
        }
    }
    return p + shift;
}
