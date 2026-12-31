shader_type spatial;
// Vitre d'eau : tout ce qui est derrière est multiplié par la teinte. Pas de lecture de profondeur, donc rapide.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 teinte : source_color = vec3(0.36, 0.72, 0.65);

void fragment() {
	ALBEDO = teinte;
}
