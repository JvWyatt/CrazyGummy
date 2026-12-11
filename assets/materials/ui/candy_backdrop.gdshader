shader_type canvas_item;
// Fondo "confitería nocturna": degradado, halos de caramelo, rayos giratorios
// suaves y burbujas de azúcar que ascienden. Sin texturas; barato en GL
// Compatibility (un único quad, bucle fijo de 14 burbujas).

uniform vec3 top_color : source_color = vec3(0.16, 0.07, 0.30);
uniform vec3 bottom_color : source_color = vec3(0.05, 0.05, 0.14);
uniform vec3 glow_a : source_color = vec3(0.95, 0.30, 0.55);
uniform vec3 glow_b : source_color = vec3(0.20, 0.85, 0.80);
uniform float glow_strength : hint_range(0.0, 1.0) = 0.30;
uniform float ray_strength : hint_range(0.0, 0.3) = 0.05;
uniform float bubble_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec2 ray_center = vec2(0.5, 0.3);
uniform float aspect = 1.78;

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x, uv.y * aspect);
	vec3 color = mix(top_color, bottom_color, smoothstep(0.0, 0.9, uv.y));
	// Halos de color en esquinas opuestas.
	color += glow_a * glow_strength * smoothstep(0.85, 0.0, distance(p, vec2(0.02, 0.22 * aspect)));
	color += glow_b * glow_strength * smoothstep(0.80, 0.0, distance(p, vec2(1.0, 0.66 * aspect)));
	// Rayos lentos detrás del protagonista.
	vec2 d = p - vec2(ray_center.x, ray_center.y * aspect);
	float rays = smoothstep(0.0, 0.6, sin(atan(d.y, d.x) * 14.0 + TIME * 0.18));
	color += vec3(1.0, 0.78, 0.9) * rays * ray_strength * smoothstep(0.9, 0.05, length(d));
	// Burbujas de azúcar.
	for (int i = 0; i < 14; i++) {
		float k = float(i);
		float radius = mix(0.012, 0.055, hash(k + 3.0));
		float speed = mix(0.012, 0.045, hash(k + 7.0));
		float y = fract(hash(k + 11.0) - TIME * speed / aspect);
		vec2 center = vec2(hash(k) + sin(TIME * 0.4 + k) * 0.02, mix(-0.1, 1.1, y) * aspect);
		float dist = distance(p, center);
		float body = smoothstep(radius, radius * 0.82, dist);
		float rim = body * smoothstep(radius * 0.45, radius, dist);
		float shine = smoothstep(radius * 0.22, 0.0, distance(p, center - vec2(radius * 0.35)));
		vec3 tint = mix(glow_a, glow_b, hash(k + 5.0));
		color += tint * (body * 0.18 + rim * 0.5) * bubble_strength + vec3(shine) * bubble_strength * 0.5;
	}
	// Viñeta para asentar la interfaz.
	color *= mix(0.62, 1.0, smoothstep(0.95, 0.25, distance(uv, vec2(0.5, 0.45))));
	COLOR = vec4(color, 1.0);
}
