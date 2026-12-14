shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Miel de caña cristalizada: ámbar oscuro, denso, con reflejos cálidos.
uniform vec4 amber : source_color = vec4(0.57, 0.22, 0.035, 1.0);
uniform vec4 honey : source_color = vec4(0.88, 0.48, 0.12, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.94;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.5);
	float facet = sin(UV.x * 25.0 + sin(UV.y * 19.0) * 0.7) * 0.5 + 0.5;
	vec3 tint = mix(amber.rgb, honey.rgb, facing * 0.65 + facet * 0.12);
	ALBEDO = tint;
	METALLIC = 0.0;
	ROUGHNESS = 0.19 + facet * 0.08;
	SPECULAR = 0.8;
	EMISSION = tint * 0.10 + honey.rgb * edge * 0.08;
	ALPHA = mix(opacity, 0.99, edge);
}
