shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Terrón de azúcar moreno / miel de caña cristalizada. Color principal #5D3E19 (de frente);
// los bordes y las facetas oscurecen hacia `shade` y los reflejos cálidos usan `honey`.
uniform vec4 base_color : source_color = vec4(0.3647, 0.2431, 0.0980, 1.0);  // #5D3E19
uniform vec4 shade : source_color = vec4(0.2275, 0.1490, 0.0627, 1.0);          // #3A2610
uniform vec4 honey : source_color = vec4(0.62, 0.44, 0.20, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.94;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.5);
	float facet = sin(UV.x * 25.0 + sin(UV.y * 19.0) * 0.7) * 0.5 + 0.5;
	vec3 tint = mix(shade.rgb, base_color.rgb, clamp(0.35 + facing * 0.65 - facet * 0.06, 0.0, 1.0));
	ALBEDO = tint;
	METALLIC = 0.0;
	ROUGHNESS = 0.19 + facet * 0.08;
	SPECULAR = 0.8;
	EMISSION = tint * 0.10 + honey.rgb * edge * 0.08;
	ALPHA = mix(opacity, 0.99, edge);
}
