shader_type spatial;
uniform sampler2D field : filter_nearest, repeat_disable;
uniform sampler2D animals : filter_nearest, repeat_disable;
uniform int overlay = 0;
uniform int biome = 0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 uv = p.xz / 512.0 + 0.5;
	vec2 info = texture(field,uv).rg;
	float pattern = sin(p.x*0.7 + sin(p.z*1.4))*sin(p.z*0.43 + sin(p.x*0.34));
	vec3 meadow = mix(vec3(.42,.22,.065),vec3(.038,.185,.087),COLOR.g);
	vec3 rock = mix(vec3(.32,.18,.11),vec3(.105,.135,.17),smoothstep(18.,53.,p.y));
	vec3 soil = mix(meadow,rock,COLOR.r);
	if (biome == 3) soil = mix(vec3(.64,.33,.12),vec3(.37,.105,.045),COLOR.r);
	if (biome == 4) soil = mix(vec3(.14,.25,.24),vec3(.78,.86,.92),smoothstep(3.,23.,p.y));
	soil = mix(vec3(.60,.43,.24),soil,COLOR.b);
	float grain = fract(sin(dot(floor(p.xz*13.),vec2(12.9898,78.233)))*43758.5453);
	ALBEDO = soil*(.95+pattern*.12+grain*.12);
	ROUGHNESS = .93;
	if (overlay != 0) {
		float v = overlay == 1 ? info.r : info.g;
		if (overlay == 3) v = texture(animals,uv).r;
		vec3 c = mix(vec3(.025,.045,.18),vec3(.025,.63,.46),min(1.,2.*v));
		c = mix(c,vec3(1.,.79,.065),max(0.,2.*v-1.));
		vec2 f = abs(fract(p.xz*.25)-.5);
		float border = smoothstep(.465,.5,max(f.x,f.y));
		ALBEDO = c * .32;
		EMISSION = c*(.62-.27*border);
	}
}
