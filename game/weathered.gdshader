shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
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
	ROUGHNESS=0.91;
}
