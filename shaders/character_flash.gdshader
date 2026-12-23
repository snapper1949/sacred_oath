shader_type canvas_item;
// Preserve the sprite's alpha (including its animated hurt/invulnerability
// opacity), and tint only its existing pixels. No full-screen flashing.
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_strength);
}
