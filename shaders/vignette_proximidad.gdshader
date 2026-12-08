shader_type canvas_item;


uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform float pulso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_sombra : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	float d = length((UV - vec2(0.5)) * vec2(1.0, 0.85)) * 1.45;

	float inicio = mix(1.0, 0.25, intensidad) - pulso * 0.05;
	float sombra = smoothstep(inicio, inicio + 0.55, d);

	float alfa = sombra * smoothstep(0.0, 0.15, intensidad);
	COLOR = vec4(color_sombra.rgb, alfa * color_sombra.a);
}
