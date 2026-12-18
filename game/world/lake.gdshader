shader_type spatial;
uniform int overlay = 0;
uniform float phase = 0.;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float a = sin(p.x*.7+p.y*2.1+phase+sin(.65*p.x));
	float b = sin(p.y*4.5-phase*.73+sin(p.x*1.4+p.y*.5));
	float rim = pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	ALBEDO = mix(vec3(.008,.155,.195),vec3(.20,.56,.55),rim+.19*a*b);
	ROUGHNESS = .31;
	SPECULAR = .62;
	EMISSION = vec3(.08,.19,.17)*smoothstep(.88,1.,a*b);
	if (overlay > 0) {
		ALBEDO = vec3(.025,.055,.08);
		EMISSION = vec3(.02,.055,.09);
	}
}
