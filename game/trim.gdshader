shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D trim : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int tier=1;
varying vec4 finish;
void vertex(){
	// Swatches in the existing vinyl / brushed metal / fabric atlas.
	vec3 c=COLOR.rgb;
	float blue=step(0.53,c.b)*step(0.2,c.b-c.r)*step(0.11,c.b-c.g);
	float alloy=step(0.49,c.g)*(1.0-smoothstep(0.02,0.13,abs(c.r-c.b)));
	float lamp=step(0.99,c.r)*step(0.65,c.g)+step(0.66,c.r)*(1.0-step(0.22,c.g));
	float fabric=step(0.666,UV.y)*(1.0-step(1.0,UV.y));
	finish=vec4(blue,alloy,lamp,fabric);
}
void fragment(){
	vec3 c=COLOR.rgb;
	float grain=texture(trim,UV).r;
	float paint=finish.x;
	float alloy=finish.y;
	float cloth=finish.w;
	float rim=1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
	float coat=max(paint,alloy);
	float dark=1.0-smoothstep(0.09,0.19,c.g);
	float rough=mix(0.68,0.88,max(cloth,dark));
	ALBEDO=c*(grain*0.76+0.24);
	ROUGHNESS=mix(rough,0.39-0.11*paint,coat);
	METALLIC=0.19*paint+0.56*alloy;
	SPECULAR=0.29+coat*0.19;
	EMISSION=c*finish.z*0.57;
	if(tier>0){
		vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float ribbon=smoothstep(0.016,0.15,r.y)*(1.0-smoothstep(0.16,0.31,r.y));
		float highlight=(0.043+rim*rim*0.16)*smoothstep(-0.1,0.24,r.y);
		EMISSION+=coat*vec3(0.74,0.86,1.0)*(highlight+ribbon*(tier==2?0.11:0.063));
		// Local grain avoids screen-space derivatives across thin spokes.
		float relief=(grain-0.91)*(1.0-coat)*0.075;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(relief,-relief,0.0));
	}else{
		EMISSION+=coat*rim*rim*vec3(0.076,0.09,0.105);
	}
}
