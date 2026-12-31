shader_type spatial;
render_mode cull_disabled, blend_add, unshaded, depth_draw_never, fog_disabled, shadows_disabled;
uniform float gain=1.0;
void fragment(){
	// Depth tested, finite-support light spread around the emitter.
	vec2 offset=UV*2.0-1.0;
	float r2=dot(offset,offset);
	float edge=max(0.0,1.0-r2);
	float halo=edge*edge/(1.0+9.5*r2);
	ALBEDO=COLOR.rgb;
	ALPHA=halo*COLOR.a*gain;
}
