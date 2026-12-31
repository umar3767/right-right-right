shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, alpha_to_coverage;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool coverage;
varying vec3 tint;
void vertex(){
	float id=floor(INSTANCE_CUSTOM.a*8.0+0.5);
	tint=INSTANCE_CUSTOM.rgb*(1.0-UV.y*0.21);
	UV=(vec2(mod(id,4.0),floor(id/4.0))+UV)/vec2(4.0,2.0);
	NORMAL=vec3(0.0,1.0,0.0);
}
void fragment(){
	vec4 leaf=texture(atlas,UV);
	ALBEDO=leaf.rgb*tint;
	ROUGHNESS=0.96;
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=0.41;
	ALPHA_ANTIALIASING_EDGE=coverage?0.22:0.0;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(1536.0,768.0);
}
