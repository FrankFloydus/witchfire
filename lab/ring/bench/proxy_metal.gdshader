shader_type spatial;

// A bright strip and a cool opposing card keep the silver legible at grazing angles.
// Work in camera coordinates so rotating the shank moves its glints.
uniform vec3 silver : source_color = vec3(.73,.68,.67);
uniform vec3 cut : source_color = vec3(.19,.15,.22);

void fragment() {
    vec3 r = reflect(-VIEW,NORMAL);
    float key = smoothstep(.47,.98,dot(r,normalize(vec3(-.72,.64,.27))));
    float strip = pow(max(.0,1.0-abs(r.x+.46)*1.6),4.0);
    float edge = smoothstep(.58,.98,r.x);
    float v = min(UV.y,1.-UV.y);
    float etch = 1.0-smoothstep(.016,.052,abs(v-.204));
    float lip = 1.0-smoothstep(.015,.083,abs(v-.087));
    float finish = 1.-.91*etch;
    float halo = .035+.16*key+.13*strip+.054*edge+.08*lip;
    ALBEDO = mix(silver,cut,etch);
    ROUGHNESS = .36+.42*etch;
    METALLIC = .67;
    EMISSION = (silver*halo+vec3(.042,.060,.094)*edge)*finish;
}
