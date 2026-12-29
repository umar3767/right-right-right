shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D panorama : repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color;
uniform vec3 climate; // daylight, humidity, relief
varying float altitude;
void vertex(){ altitude=0.5-VERTEX.y/194.0; }
void fragment(){
	float v=clamp(altitude,0.01,0.99);
	vec3 data=texture(panorama,vec2(UV.x,v*0.66)).rgb;
	float light=climate.x;
	float wet=climate.y;
	float cloud=smoothstep(0.19,0.68,data.r+wet*0.19);
	float dusk=4.0*light*(1.0-light);
	vec3 air=mix(haze*vec3(0.59,0.71,0.88),haze+vec3(0.29,0.106,-0.083)*dusk,smoothstep(0.18,0.92,v));
	vec3 vapour=haze*(0.75+data.b*0.25+v*0.36-wet*0.16);
	air=mix(air,vapour+vec3(0.12,0.038,0.0)*dusk,cloud*0.84);
	vec3 ridge=texture(panorama,vec2(UV.x,clamp(v+climate.z,0.01,0.99))).rgb;
	vec3 rock=haze*(vec3(0.32,0.43,0.51)+ridge.b*0.24);
	float mist=smoothstep(0.55,0.84,v);
	vec3 mountain=mix(haze,rock,(0.22+0.42*ridge.g)*(1.0-0.84*mist)*(1.0-0.45*wet));
	ALBEDO=mix(air,mountain,smoothstep(0.0,0.25,ridge.g));
}
