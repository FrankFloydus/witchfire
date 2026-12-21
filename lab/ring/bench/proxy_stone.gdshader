shader_type spatial;
uniform vec3 clay : source_color = vec3(.53,.43,.52);
uniform float half_band = .35135;
varying vec3 local_point;

void vertex() {
    local_point = VERTEX;
}

float fleck(vec3 v) {
    v = fract(v*vec3(.1031,.103,.0973));
    v += dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}

void fragment() {
    float gap = max(0.,abs(local_point.y)-half_band);
    float contact = 1.-.54*exp(-gap*9.);
    float stone = .94+.12*fleck(floor(local_point*41.));
    float patina = 1.-.19*smoothstep(1.1,3.8,abs(local_point.y));
    ALBEDO = clay*stone*contact*patina;
    ROUGHNESS = .84;
    SPECULAR = .22;
}
