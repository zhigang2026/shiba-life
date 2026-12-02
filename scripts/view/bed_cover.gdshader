shader_type canvas_item;
uniform vec3 cloth_tone = vec3(0.78, 0.89, 1.12);
void fragment() {
	// Reuse the bed already painted in every pet-room variant. An elliptical
	// cloth mask preserves its perspective, rim, shadows and room lighting.
	vec2 p = (UV - vec2(0.685, 0.708)) / vec2(0.104, 0.072);
	float cloth = 1.0 - smoothstep(0.76, 1.0, length(p));
	COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * cloth_tone, cloth * 0.85);
}
