shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform float phase = 0.;
uniform int biome = 0;
uniform float wind = 0.;
varying vec3 paint;
void vertex() {
	float stock = textureLod(field,INSTANCE_CUSTOM.xy,0.).r;
	float size = smoothstep(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.z+.06,stock);
	float t = INSTANCE_CUSTOM.w;
	paint = mix(vec3(.025,.105,.095),mix(vec3(.29,.5,.14),vec3(.9,.41,.08),step(.87,t)),VERTEX.y);
	if (biome == 4) paint = mix(vec3(.015,.045,.052),vec3(.12,.36,.29),VERTEX.y*.2);
	if (biome == 3) paint = mix(vec3(.19,.12,.045),vec3(.79,.63,.18),VERTEX.y);
	VERTEX.x += sin(phase+6.28*t)*VERTEX.y*wind*.11;
	VERTEX *= size;
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = paint;
	EMISSION = paint*.12;
	ROUGHNESS = .84;
}
