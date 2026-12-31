shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 metres;
uniform int tier;
uniform vec3 sky_light : source_color;
void vertex(){
	metres = vec2(VERTEX.x, -VERTEX.z);
}
void fragment(){
	// UV stores signed normal distances to BOTH paths. The fork always
	// has one connected bed, including the median between the two tracks.
	float d = min(abs(UV.x),abs(UV.y));
	float separation = abs(UV.x-UV.y);
	float paved = COLOR.a;
	vec4 grit = texture(aggregate, metres / 6.0);
	float stain = texture(aggregate, metres / 24.0).r-0.5;
	float noise = grit.r-0.5;
	float chips = grit.a-0.5;
	float rut = abs(abs(d-1.91)-0.83 + stain*0.33 + noise*0.14);
	float tracks = 1.0-smoothstep(0.02,0.47,rut);
	float verge = smoothstep(3.86,4.37,d + noise*mix(0.96,0.24,paved) + stain*0.37);
	float loose = 1.0-paved*(1.0-verge);
	float relief = (grit.g-0.5)*0.39 + chips*0.66 + noise*0.206 + stain*0.17;
	float wear = (grit.b-0.5)*0.25 + tracks*(0.126+noise*0.14);
	vec3 base = mix(COLOR.rgb,vec3(0.52,0.46,0.37),verge*paved*0.77);
	base *= 1.0 + (relief+wear)*mix(0.39,1.0,loose) - 0.18*verge;
	base *= 1.0 - 0.12*smoothstep(4.8,5.7,d);
	float bank = smoothstep(4.48,5.57,d+noise*1.22+stain*0.55);
	vec3 shoulder = mix(vec3(0.285,0.29,0.175),vec3(0.56,0.41,0.26),smoothstep(0.61,0.72,COLOR.r));
	shoulder = mix(shoulder,vec3(0.68,0.725,0.75),smoothstep(0.51,0.71,COLOR.b)*(1.0-paved));
	base = mix(base,shoulder*(0.94+relief*1.35),bank*0.91);
	float aa=clamp(fwidth(d)*0.55,0.024,0.32);
	float paint = 1.0-smoothstep(0.068-aa,0.068+aa,abs(d-3.79));
	float dash = step(4.0,mod(metres.y,8.0))*(1.0-smoothstep(0.07-aa,0.07+aa,d));
	dash *= 1.0-smoothstep(0.2,1.2,separation)+smoothstep(8.4,9.1,separation);
	float opacity = paved*clamp(0.86+relief*0.92,0.1,1.0);
	base = mix(base,vec3(0.88,0.85,0.75),paint*opacity);
	base = mix(base,vec3(0.95,0.77,0.44),dash*opacity);
	float wet=UV2.x;
	float film=wet*paved*(1.0-verge)*smoothstep(-0.13,0.17,stain+noise*0.56+tracks*0.054);
	float glint=1.0-max(0.0,dot(NORMAL,VIEW));
	float sky=glint*glint*film;
	if(tier>0){
		vec3 bump=vec3(grit.g-0.5,0.0,chips)*(0.042+loose*0.12);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*bump);
		if(tier==2){
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			sky*=0.56+0.64*smoothstep(0.06,0.27,ray.y+noise*0.24);
		}
	}
	ALBEDO=base*UV2.y*(1.0-wet*0.16-film*0.21);
	EMISSION=sky_light*sky*(tier==0?0.16:0.31);
	ROUGHNESS=clamp(0.93+noise*0.12-wet*0.15-film*0.52,0.28,1.0);
	SPECULAR=0.15+film*0.34;
}
