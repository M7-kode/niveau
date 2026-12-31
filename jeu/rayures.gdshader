shader_type spatial;
// Contraste renforcé : bandes obliques sur ce que le papier ne doit pas toucher.
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
uniform vec3 couleur : source_color = vec3(0.055, 0.141, 0.133);
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fract((monde.x + monde.y) * 4.0) > 0.28) {
		discard;
	}
	ALBEDO = couleur;
}
