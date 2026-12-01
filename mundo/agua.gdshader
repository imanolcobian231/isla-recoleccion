// AGUA QUE SE MUEVE (Mundo): shader escrito a mano.
// vertex(): sube y baja cada vértice sumando DOS OLAS. Cada ola avanza en una dirección d (un
// vector unitario en el piso): su altura en el punto p es  A · sin(k · (d·p) + ω · t)
//   A = amplitud (metros), k = 2π / largo (número de onda), ω = qué tan rápido avanza,
//   d·p = producto punto: cuánto avanzó p en la dirección de la ola.
// Con dos direcciones y largos distintos no se forma una cuadrícula.
// La NORMAL sale de las DERIVADAS de la altura: si y = f(x, z), la normal es
// normalizar(−∂f/∂x, 1, −∂f/∂z). La derivada de sin(u) es cos(u)·u′. Sin esto la luz no
// vería las olas.
// fragment(): color entre profundo y claro según la altura de la ola, y un brillo fuerte.
shader_type spatial;

uniform vec4 color_profundo : source_color = vec4(0.04, 0.30, 0.55, 1.0);
uniform vec4 color_claro : source_color = vec4(0.16, 0.55, 0.75, 1.0);
uniform float altura_ola = 0.12;   // metros (amplitud de cada ola)
uniform float largo_ola = 9.0;     // metros entre cresta y cresta de la ola grande
uniform float velocidad = 1.2;     // qué tan rápido avanzan

varying float altura_relativa;

void vertex() {
	// Posición en el mundo (no local): así las olas no dependen de dónde esté el plano
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 d1 = normalize(vec2(0.8, 0.6));     // dirección de la ola grande
	vec2 d2 = normalize(vec2(-0.35, 0.94));  // dirección de la ola chica
	float k1 = 6.2831853 / largo_ola;        // número de onda: 2π / largo
	float k2 = 6.2831853 / (largo_ola * 0.61);
	float fase1 = k1 * dot(d1, p) + TIME * velocidad;
	float fase2 = k2 * dot(d2, p) + TIME * velocidad * 1.37;
	float y = altura_ola * (sin(fase1) + 0.6 * sin(fase2));
	VERTEX.y += y;
	// Derivadas: ∂/∂x de sin(k·(d·p) + ωt) = cos(…)·k·d.x  (y lo mismo con z y d.y)
	float c1 = altura_ola * k1 * cos(fase1);
	float c2 = altura_ola * 0.6 * k2 * cos(fase2);
	float dydx = c1 * d1.x + c2 * d2.x;
	float dydz = c1 * d1.y + c2 * d2.y;
	NORMAL = normalize(vec3(-dydx, 1.0, -dydz));
	altura_relativa = y / (1.6 * altura_ola);  // de −1 a 1
}

void fragment() {
	ALBEDO = mix(color_profundo.rgb, color_claro.rgb, 0.4 + 0.35 * altura_relativa);
	ROUGHNESS = 0.15;   // liso: el sol se refleja como un brillo
	SPECULAR = 0.6;
}
