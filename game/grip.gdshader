shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool glove;
uniform bool detail;
uniform vec2 bend;
varying vec3 mm;

void vertex(){
	mm=VERTEX*1000.0;
	if(glove){
		float t=clamp((VERTEX.z-0.055)/0.044,0.0,1.0);
		VERTEX.xy+=bend*t*t*(3.0-2.0*t);
		NORMAL=normalize(vec3(NORMAL.xy,NORMAL.z-dot(NORMAL.xy,bend)*(6.0/0.044)*t*(1.0-t)));
	}
}

float stripe(float distance_mm,float radius){
	return 1.0-smoothstep(radius-0.5,radius+0.6,abs(distance_mm));
}

void fragment(){
	vec3 p=mm;
	float grain=texture(weave,vec2(UV.x,(glove?0.67:0.0)+fract(UV.y)*0.32)).r;
	vec3 base=COLOR.rgb;
	float rim=1.0-clamp(dot(VIEW,NORMAL),0.0,1.0);
	float light=clamp(0.71+0.48*NORMAL.y-0.12*NORMAL.x+0.25*NORMAL.z,0.37,1.19);
	if(glove){
		float cuff=p.z-0.21*(p.y+30.0);
		float panel=p.z+0.31*p.x+0.004*p.y*p.y;
		float web=smoothstep(5.0,20.0,p.x);
		float joint=abs(mod(p.y+0.06*(p.z-35.0),23.5)-11.75);
		float pad=length(vec2(joint*1.48,(panel-47.0)*0.77));
		float thread=0.76+0.24*sin(p.y*1.55+p.x*0.69);
		float insert=stripe(pad,13.0)*web;
		float binding=p.z+0.4*p.x+0.16*p.y-23.0;
		float piping=p.x-20.0+0.28*(p.z-33.0);
		float index=smoothstep(32.0,39.0,p.y)*stripe(p.z-29.0,28.0);
		base+=vec3(0.35,0.37,0.4)*stripe(piping,0.84)*index;
		base+=vec3(0.29,0.16,0.06)*stripe(piping-3.3,0.65)*index;
		float saddle=(1.0-web)*stripe(binding,9.0);
		base*=0.64+0.61*insert+0.24*saddle;
		base+=vec3(0.16,0.17,0.18)*thread*(stripe(pad-13.0,0.65)*web+stripe(abs(binding)-9.0,0.65)*(1.0-web));
		base*=1.0-0.36*smoothstep(77.0,81.0,cuff);
		base+=vec3(0.27,0.29,0.31)*stripe(cuff-76.0,1.25);
		base+=vec3(0.61,0.32,0.09)*stripe(cuff-80.0,1.15);
		float tab=p.y+31.0+0.38*(p.z-88.0);
		base+=vec3(0.61,0.64,0.66)*stripe(cuff-90.0,4.0)*stripe(abs(tab)-4.5,1.45)*web;
		if(detail){
			float hole=length(mod(vec2(p.y,p.z+0.36*p.x),4.3)-2.15);
			base*=1.0-0.34*stripe(hole,0.76)*insert;
			base*=1.0-0.25*stripe(cuff-88.0,7.5)*abs(sin(p.y*1.8));
		}
		// Wrap a stretch panel from the first knuckle down the radial side.
		vec2 uv=vec2(p.x+0.28*p.z-38.0,p.z-0.55*p.y-47.0);
		float patch_edge=length(vec2(uv.x,uv.y*0.48));
		float patch_mask=stripe(patch_edge,13.8);
		float welt=stripe(patch_edge-14.0,0.8);
		base+=vec3(0.085,0.094,0.106)*patch_mask+vec3(0.24,0.25,0.27)*welt*thread;
		float bars=uv.y+0.63*abs(uv.x);
		base+=vec3(0.54,0.57,0.59)*stripe(bars-11.0,1.7)*stripe(uv.x,8.0);
		base+=vec3(0.57,0.29,0.08)*stripe(bars-16.0,1.3)*stripe(uv.x,8.0);
		if(detail){
			float vents=length(mod(uv+vec2(0.0,uv.x*0.4),5.0)-2.5);
			base*=1.0-0.53*stripe(vents,1.05)*patch_mask*(1.0-smoothstep(-7.0,0.0,uv.y));
		}
		ROUGHNESS=0.79-insert*0.31-saddle*0.21-patch_mask*0.12;
		EMISSION=vec3(0.10,0.113,0.135)*rim*rim+base*0.40*light;
	}else{
		// Nail loops use vertex alpha as a material mask, never as opacity.
		float nail=1.0-COLOR.a;
		float dx=p.x-7.5+0.36*(p.y-26.0);
		float ip=p.y-25.0-0.34*dx+0.029*dx*dx+0.31*sin(dx*0.91);
		float crease=(stripe(ip,0.47)+0.66*stripe(ip+3.0,0.53)+0.38*stripe(ip-2.4,0.48))
			*(1.0-smoothstep(4.0,11.0,abs(dx)))*smoothstep(56.0,63.0,p.z);
		float tendon=p.x+0.41*p.y-23.0+2.0*sin(p.z*0.17);
		float thumb=smoothstep(40.0,58.0,p.z)*stripe(p.y+24.0,36.0);
		base*=1.0-0.18*crease;
		base+=vec3(0.016,0.014,0.012)*stripe(tendon,3.3)*thumb;
		base-=vec3(0.037,0.006,0.0)*stripe(tendon-8.0,1.3)*thumb;
		if(detail){
			// Dorsal folds around the bent finger joints, mottling and pores.
			float across=mod(p.y+11.0,24.0)-12.0;
			float pip=p.z+24.0+0.023*across*across;
			float knuckle=stripe(abs(pip)-1.6,0.48)*smoothstep(18.0,25.0,p.x)*stripe(across,8.0);
			float pores=texture(weave,vec2(UV.y*0.34,0.15+0.25*(UV.x-0.5))).r-0.9;
			float mottle=texture(weave,p.xy*0.00094+vec2(0.22,0.17)).r-0.9;
			base*=(1.0-0.19*knuckle+(pores*0.29+mottle*0.17)*(1.0-0.75*nail));
			base+=vec3(0.023,0.008,0.005)*stripe(ip+1.0,0.63)*stripe(dx,8.0)*smoothstep(56.0,63.0,p.z);
		}
		ROUGHNESS=0.68-0.37*nail;
		EMISSION=base*vec3(0.083,0.042,0.028)*(1.0+rim);
	}
	ALBEDO=base*(0.82+grain*0.19)*light;
	if(detail){
		float relief=(grain-0.91)*(glove?0.12:0.055);
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(relief,-relief,0.0));
	}
	SPECULAR=glove?0.32:0.28;
}
