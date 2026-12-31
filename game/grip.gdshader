shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool glove;
uniform bool detail;
varying vec3 mm;
void vertex(){
	mm=VERTEX*1000.0;
}
void fragment(){
	vec3 p=mm;
	float grain=texture(weave,vec2(UV.x,(glove?0.67:0.0)+fract(UV.y)*0.32)).r;
	vec3 base=COLOR.rgb;
	float rim=1.0-clamp(dot(VIEW,NORMAL),0.0,1.0);
	if(glove){
		// Piped suede reinforcement across the metacarpals and ribbed cuff.
		float edge=p.z+0.27*p.x+0.004*p.y*p.y;
		float band=abs(edge-64.0);
		float facing=smoothstep(-9.0,5.0,p.x);
		base=mix(base,vec3(0.095,0.105,0.125),facing*(1.0-smoothstep(10.0,11.0,band)));
		float seam=(1.0-smoothstep(0.45,1.45,abs(band-10.0)))*facing;
		base+=vec3(0.19,0.2,0.21)*seam*(0.7+0.3*sin(p.y*1.4));
		float fold=abs(p.z-85.0+0.13*p.y);
		base+=vec3(0.42,0.28,0.13)*(1.0-smoothstep(1.0,2.0,fold));
		float padding=smoothstep(22.0,31.0,p.x)*smoothstep(11.0,22.0,p.z)*(1.0-smoothstep(34.0,43.0,p.z));
		base+=padding*vec3(0.075,0.08,0.085);
		ROUGHNESS=mix(0.78,0.49,padding);
		EMISSION=vec3(0.033,0.038,0.05)*rim*rim;
	}else{
		// Distal thumbnail, pale free edge, cuticle and the two IP creases.
		vec2 uv=vec2((p.x+1.3+(p.y-32.0)*0.13)/7.4,(p.y-32.0)/8.6);
		float nail=length(uv*uv);
		float mask=smoothstep(54.0,57.0,p.z)*(1.0-smoothstep(0.9,1.12,nail));
		float fold=abs(abs(p.y-18.5+0.023*p.x*p.x)-1.6);
		base*=1.0-0.12*(1.0-smoothstep(0.25,1.25,fold))*smoothstep(57.0,63.0,p.z)*(1.0-smoothstep(9.0,14.0,abs(p.x)));
		base=mix(base,vec3(0.95,0.70,0.62)+vec3(0.036,0.105,0.115)*smoothstep(0.57,0.81,uv.y),mask);
		ROUGHNESS=0.69-0.28*mask;
		EMISSION=base*vec3(0.058,0.028,0.022)*(1.0+rim);
	}
	float fill=clamp(0.77+0.34*NORMAL.y+0.22*NORMAL.z,0.54,1.1);
	ALBEDO=base*(0.88+grain*0.14)*fill;
	if(glove){ EMISSION+=base*0.23*fill; }
	if(detail){
		float relief=(grain-0.91)*(glove?0.12:0.04);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(relief,-relief,0.0));
	}
	SPECULAR=glove?0.25:0.31;
}
