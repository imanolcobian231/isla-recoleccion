// BANDAS DE LUZ (Mundo): iluminación «de caricatura» escrita a mano, para las hojas.
// La luz difusa normal (Lambert) es el COSENO del ángulo entre la normal N y la dirección de la
// luz L: dot(N, L). Va suave de 1 (de frente) a 0 (de lado). Aquí ese valor se CUANTIZA en
// `bandas` escalones: floor(d · bandas) / (bandas − 1), que da los tonos 0, 1/(b−1), …, 1.
// Con 2 bandas solo hay luz y sombra; con 4 hay cuatro tonos. ATTENUATION trae la sombra de los
// objetos y lo que se debilita la luz con la distancia. La parte oscura no queda negra porque
// el cielo (luz ambiental) se suma aparte.
shader_type spatial;

uniform vec4 color : source_color = vec4(0.27, 0.62, 0.26, 1.0);
uniform int bandas : hint_range(1, 8) = 2;

void fragment() {
	ALBEDO = color.rgb;
	ROUGHNESS = 1.0;
}

// Se llama una vez por cada luz que toca este píxel
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;  // Lambert × sombra
	float escalon = d;                                               // con 1 banda: Lambert normal
	if (bandas > 1) {
		escalon = min(floor(d * float(bandas)) / float(bandas - 1), 1.0); // cuantizar
	}
	// LIGHT_COLOR ya viene multiplicado por π (así lo manda Godot); por eso se divide
	DIFFUSE_LIGHT += escalon * LIGHT_COLOR / PI;
}
