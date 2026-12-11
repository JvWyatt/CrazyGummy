shader_type canvas_item;
// Destello perimetral: tiñe los bordes y deja libre el centro de juego.

uniform vec4 tint : source_color = vec4(1.0, 0.1, 0.2, 0.0);

void fragment() {
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float edge = max(smoothstep(0.55, 1.0, d.x), smoothstep(0.7, 1.0, d.y));
	COLOR = vec4(tint.rgb, tint.a * edge);
}
