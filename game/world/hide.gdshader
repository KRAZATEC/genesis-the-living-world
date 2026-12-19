shader_type spatial;
instance uniform float warmth = 0.0;
void fragment() {
    vec3 pigment = COLOR.rgb * vec3(1.0 + warmth, 1.0, 1.0 - warmth);
    ALBEDO = pigment;
    EMISSION = pigment * .20;
    ROUGHNESS = .78;
    SPECULAR = .25;
}
