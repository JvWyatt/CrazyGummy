shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back, diffuse_burley, specular_schlick_ggx;

// Un único shader para las gomitas: sin texturas, lectura de pantalla ni bucles.
uniform vec4 primary_color : source_color = vec4(0.9490196, 0.2196078, 0.2901961, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.1254902, 0.9019608, 0.7568627, 1.0);
uniform float opacity : hint_range(0.70, 0.98, 0.01) = 0.86;
uniform float surface_roughness : hint_range(0.12, 0.65, 0.01) = 0.24;
uniform float specular_strength : hint_range(0.0, 1.0, 0.01) = 0.48;
uniform float rim_strength : hint_range(0.0, 0.6, 0.01) = 0.30;
uniform float edge_opacity : hint_range(0.0, 0.20, 0.01) = 0.08;
uniform float volume_contrast : hint_range(0.0, 0.3, 0.01) = 0.15;
uniform int pattern_mode : hint_range(0, 4, 1) = 0;
uniform float pattern_scale : hint_range(1.0, 32.0, 0.5) = 12.0;
uniform float pattern_mix : hint_range(0.0, 1.0, 0.05) = 0.75;
uniform float sugar_amount : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform float sugar_scale : hint_range(12.0, 70.0, 1.0) = 38.0;
// Solo cubos: coordenadas normalizadas y zonas grandes, independientes del GLB.
uniform bool cube_visual_enabled = false;
uniform int cube_pattern : hint_range(0, 6, 1) = 0;
uniform vec3 cube_axis = vec3(0.0, 1.0, 0.0);
uniform vec3 cube_bounds_min = vec3(0.0);
uniform vec3 cube_bounds_size = vec3(1.0);
uniform mat4 pattern_transform = mat4(1.0);
uniform vec3 pattern_bounds_min = vec3(0.0);
uniform vec3 pattern_bounds_size = vec3(1.0);
uniform float pattern_split : hint_range(0.1, 0.9) = 0.5;
uniform float pattern_width : hint_range(0.1, 0.4) = 0.20;
uniform float pattern_contrast : hint_range(0.0, 0.6) = 0.48;
uniform float pattern_frequency : hint_range(1.0, 6.0) = 3.0;
uniform int sugar_coverage : hint_range(0, 1, 1) = 0;
uniform float premium_finish : hint_range(0.0, 1.0) = 0.0;
uniform float gold_finish : hint_range(0.0, 1.0) = 0.0;
uniform float soft_finish : hint_range(0.0, 1.0) = 0.0;
uniform int core_shape : hint_range(0, 1, 1) = 0;
uniform bool braid_radial = false;
uniform float product_bend_amount : hint_range(0.0, 0.2) = 0.0;
uniform vec3 product_bend_axis = vec3(0.0, 1.0, 0.0);
uniform float product_bend_phase = 0.0;

varying vec3 candy_position;

void vertex() {
	// Coordenadas del modelo original: el squash/stretch permanece en su nodo.
	candy_position = (pattern_transform * vec4(VERTEX, 1.0)).xyz;
	if (product_bend_amount > 0.0) {
		vec3 p = (VERTEX - cube_bounds_min) / max(cube_bounds_size, vec3(0.0001)) - vec3(0.5);
		float along = dot(p, product_bend_axis);
		float length_axis = dot(cube_bounds_size, abs(product_bend_axis));
		VERTEX.x += product_bend_amount * length_axis * along
			* (sin(product_bend_phase + along * 5.0) - sin(product_bend_phase));
	}
}

float grain_hash(vec3 cell) {
	return fract(sin(dot(cell, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec3 tint = primary_color.rgb;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - facing, 3.0);
	float blend = 0.0;
	if (!cube_visual_enabled && pattern_mode == 1) {
		blend = smoothstep(0.08, 0.90, candy_position.y);
	} else if (!cube_visual_enabled && pattern_mode == 2) {
		float ribbon = sin((candy_position.y + candy_position.x * 0.35) * pattern_scale);
		blend = smoothstep(-0.25, 0.25, ribbon);
	} else if (!cube_visual_enabled && pattern_mode == 3) {
		float vein = sin((candy_position.x + candy_position.y) * pattern_scale
			+ sin(candy_position.z * 9.0) * 2.0 + sin(candy_position.y * 7.0) * 2.0);
		blend = smoothstep(0.35, 0.95, vein);
	} else if (!cube_visual_enabled && pattern_mode == 4) {
		// Nácar/iridiscencia estilizados: cambia con la luz, no con una animación idle.
		blend = pow(1.0 - facing, 0.7);
	}
	tint = mix(tint, secondary_color.rgb, blend * pattern_mix);
	vec3 sugar_position = candy_position;
	float sugar_zone = 1.0;
	if (cube_visual_enabled) {
		vec3 p = (candy_position - pattern_bounds_min) / max(pattern_bounds_size, vec3(0.0001));
		float zone = dot(p, cube_axis);
		blend = 0.0;
		if (cube_pattern == 1) {
			blend = smoothstep(pattern_split - 0.025, pattern_split + 0.025, zone);
		} else if (cube_pattern == 4) {
			// Dos cintas entrelazadas amplias; no depende de microtextura.
			float braid = sin((zone * pattern_frequency + p.x * 0.65 + p.z * 0.25) * 6.283185);
			if (braid_radial) {
				float around = atan(p.y - 0.5, p.x - 0.5);
				braid = sin(around * 3.0 + p.z * 6.283185);
			}
			blend = smoothstep(-0.18, 0.18, braid);
		} else if (cube_pattern == 6) {
			// Núcleo dentro de un contorno: lectura frontal, lateral y posterior.
			vec3 center = abs(p - vec3(0.5));
			float core = min(max(center.x, center.y), min(max(center.x, center.z), max(center.y, center.z)));
			blend = 1.0 - smoothstep(pattern_width - 0.025, pattern_width + 0.025, core);
			if (core_shape == 1) {
				vec2 heart = (p.xy - vec2(0.5, 0.53)) / pattern_width;
				float h = dot(heart, heart) - 1.0;
				float outline = h * h * h - heart.x * heart.x * heart.y * heart.y * heart.y;
				blend = 1.0 - smoothstep(-0.05, 0.05, outline);
			}
		}
		sugar_zone = sugar_coverage == 1 ? blend : 1.0;
		// Contraste de valor garantizado incluso si ambos colores runtime coinciden.
		vec3 secondary = mix(secondary_color.rgb, vec3(1.0), pattern_contrast);
		tint = cube_pattern == 0 ? primary_color.rgb : mix(primary_color.rgb * 0.78, secondary, blend);
		sugar_position = p;
	}
	float roughness = surface_roughness;
	if (sugar_amount > 0.0) {
		float grain = grain_hash(floor(sugar_position * sugar_scale));
		float sugar = smoothstep(0.58, 0.90, grain) * sugar_amount * sugar_zone;
		// Velo mate amplio: el azúcar no depende únicamente de granos diminutos.
		if (cube_visual_enabled) {
			tint = mix(tint, vec3(1.0, 0.97, 0.93), sugar_amount * sugar_zone * 0.24);
			roughness = mix(roughness, 0.62, sugar_amount * sugar_zone);
		}
		tint = mix(tint, vec3(1.0, 0.97, 0.93), sugar * 0.62);
		roughness = mix(roughness, 0.72, sugar);
		NORMAL = normalize(NORMAL + vec3(grain - 0.5, fract(grain * 7.0) - 0.5, 0.0) * sugar_amount * 0.12);
	}
	// Difusión de gelatina: volumen gomoso denso con scattering sutil, sin parecer vidrio.
	tint = mix(tint, vec3(1.0), soft_finish * 0.45);
	float inner_density = pow(facing, 1.2) * 0.12;
	ALBEDO = tint * (mix(1.0 - volume_contrast, 1.05, facing) + inner_density);
	// Acabado final: metal/reflejos dorados sobre el tinte runtime, sin fijarlo.
	if (gold_finish > 0.0) {
		vec3 reflected = reflect(-normalize(VIEW), normalize(NORMAL));
		float softbox = smoothstep(-0.45, -0.22, reflected.y) * (1.0 - smoothstep(0.30, 0.52, reflected.y));
		float sparkle = pow(max(0.0, sin(reflected.x * 2.8 + reflected.y * 1.8 + TIME * 1.5)), 6.0) * 0.05;
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.84, 0.40), (softbox * 0.48 + sparkle + edge * 0.20) * gold_finish);
		// Softbox del oro existente, solo para el final. Sin probe ni postproceso.
		EMISSION = (tint * 0.28 + vec3(1.0, 0.84, 0.40) * softbox * 0.48
			+ vec3(1.0, 0.95, 0.65) * sparkle) * gold_finish;
	}
	// Lustre suave para variantes premium: sigue siendo gummy, no metal.
	ALBEDO = mix(ALBEDO, mix(tint, vec3(1.0), 0.35), edge * premium_finish * 0.45);
	// Gelatina: luz que atraviesa el borde, rebote inferior y reflejo de ventana.
	// El azúcar (rugosidad alta) apaga el brillo; el oro usa su propio acabado.
	vec3 jelly_normal = normalize(NORMAL);
	float gloss = 1.0 - smoothstep(0.22, 0.6, roughness);
	float window = smoothstep(0.90, 0.985, dot(reflect(-normalize(VIEW), jelly_normal), normalize(vec3(-0.42, 0.55, 0.72))));
	float bounce = smoothstep(0.45, 1.0, dot(jelly_normal, normalize(vec3(0.35, -0.82, 0.45))));
	EMISSION += (tint * (edge * 0.38 + bounce * 0.34 + 0.05) + vec3(window * gloss * 0.62)) * (1.0 - gold_finish);
	METALLIC = gold_finish;
	ROUGHNESS = roughness;
	SPECULAR = specular_strength;
	RIM = rim_strength;
	RIM_TINT = 0.55;
	ALPHA = clamp(opacity + edge * edge_opacity, 0.82, 0.94);
}
