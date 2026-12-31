shader_type spatial;
// Surface vue du dessus : aplat vert, reflets lents en bandes, ronds autour du bateau.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 couleur : source_color = vec3(0.30, 0.68, 0.61);
uniform vec3 ecume : source_color = vec3(0.75, 0.94, 0.88);
uniform vec2 bateau = vec2(0.0, -1.2);
uniform float mouvement = 1.0; // 0 = mouvements réduits
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.35 * mouvement;
	float bande = sin(monde.x * 1.7 + monde.z * 3.1 + t) * sin(monde.x * 0.9 - monde.z * 2.3 - t * 1.3);
	vec2 d = (monde.xz - bateau) * vec2(1.0, 1.75);
	float r = length(d);
	float rond = smoothstep(0.09, 0.05, abs(fract(r * 3.2 - t * 1.5) - 0.5)) * smoothstep(1.35, 0.6, r) * step(0.58, r);
	ALBEDO = mix(couleur, ecume, clamp(smoothstep(0.55, 0.60, bande) * 0.22 + rond * 0.8, 0.0, 1.0));
	ALPHA = 0.72 + rond * 0.25;
}
