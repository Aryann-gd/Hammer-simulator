shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 skin_color : source_color = vec4(0.96, 0.80, 0.18, 1.0);
uniform sampler2D face_tex : source_color, filter_linear_mipmap;

void fragment() {
	vec4 face = texture(face_tex, UV);
	// Blend skin color under transparent areas, and crisp face details (eyes, mouth) over top
	ALBEDO = mix(skin_color.rgb, face.rgb, face.a);
	ROUGHNESS = 0.5;
	METALLIC = 0.0;
}

