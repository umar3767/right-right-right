shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform int tier;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap;
varying vec3 metre;
void vertex(){
	metre=VERTEX;
}
void fragment(){
	// Oblique projection keeps vertical rock faces and forest floor in scale.
	vec2 stone=vec2(metre.x+metre.z*0.75,metre.y+metre.z*0.25);
	vec4 patina=texture(aggregate,stone/4.0);
	float grain=texture(aggregate,stone.yx*vec2(1.0,0.25)).r-0.5;
	float value=(patina.r-0.5)*0.48+grain*0.32+(patina.g-0.5)*0.26;
	float moss=smoothstep(0.61,0.84,patina.r+grain*0.12);
	ALBEDO=COLOR.rgb*(0.94+value)*mix(vec3(1.0),vec3(0.83,0.9,0.69),moss);
	float metal=step(0.72,COLOR.g)*(1.0-smoothstep(0.01,0.045,abs(COLOR.r-COLOR.b)));
	ROUGHNESS=clamp(0.9+grain*0.22-metal*0.46,0.32,1.0);
	METALLIC=metal*0.46;
	SPECULAR=0.12+0.26*metal;
	if(tier>0){
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(patina.g-0.5,grain,patina.a-0.5)*(0.14-0.12*metal));
	}
	// Warm tube fixtures use their own vertex swatch.
	EMISSION=vec3(0.68,0.49,0.28)*step(0.99,COLOR.r)*step(0.87,COLOR.g);
}
