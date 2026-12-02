shader_type canvas_item;
render_mode unshaded;
// Local, tracked warm-fur mask. Cream muzzle/paws and meadow retain source colors.
uniform vec4 fur_box = vec4(0.0, 0.2, 0.54, 0.76);
varying vec4 item_tint;
void vertex() { item_tint = COLOR; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 local = (UV - fur_box.xy) / max(fur_box.zw, vec2(0.001));
	float region = step(0.0, local.x) * step(local.x, 1.0) * step(0.0, local.y) * step(local.y, 1.0);
	float warm = smoothstep(0.07, 0.13, source.r - source.g) * smoothstep(0.11, 0.25, source.g - source.b);
	warm *= smoothstep(0.50, 0.64, source.r);
	float upper = 1.0 - smoothstep(0.46, 0.86, local.y);
	float tips = hash(floor(local * vec2(650.0, 550.0)));
	float amount = region * warm * upper * (0.59 + 0.22 * tips);
	vec3 charcoal = source.rgb * vec3(0.20, 0.27, 0.32);
	COLOR = vec4(mix(source.rgb, charcoal, amount), source.a) * item_tint;
}
