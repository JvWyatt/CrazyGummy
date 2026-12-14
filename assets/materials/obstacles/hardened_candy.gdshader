shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Terrón de azúcar moreno / miel de caña cristalizada. Color principal #825723 (de frente);
// los bordes y las facetas oscurecen hacia `shade` y los reflejos cálidos usan `honey`.
uniform vec4 base_color : source_color = vec4(0.5098, 0.3412, 0.1373, 1.0);  // #825723
uniform vec4 shade : source_color = vec4(0.3294, 0.2, 0.0706, 1.0);          // #543312
uniform vec4 honey : source_color = vec4(0.78, 0.55, 0.26, 1.0);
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
