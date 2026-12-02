shader_type canvas_item;
uniform vec2 art_size = vec2(160.0, 154.0);
uniform bool native_left = false;
uniform float clock = 0.0;
uniform float tail_phase = 0.0;
uniform float fear = 0.0;
uniform float phase = 0.0;
uniform float wag = 0.0;
uniform float stride = 0.0;
uniform float breath = 0.0;
uniform float fold = 0.0;
uniform float tight = 0.0;
uniform vec2 tail = vec2(0.2, 0.3);
uniform vec2 tail_radius = vec2(0.17, 0.20);
uniform vec2 tail_base = vec2(0.16, 0.34);
uniform vec2 tail_axis = vec2(0.0, -1.0);
uniform vec2 chest = vec2(0.58, 0.48);
uniform vec2 ear = vec2(0.73, 0.10);
uniform vec2 ear_radius = vec2(0.075, 0.12);
uniform vec2 ear_base = vec2(0.74, 0.20);
uniform vec2 eye_a = vec2(0.78, 0.19);
uniform vec2 eye_b = vec2(0.89, 0.19);
uniform vec2 eye_radius = vec2(0.025, 0.021);
uniform vec2 eye_axis = vec2(1.0, 0.0);
uniform float blink = 0.0;
uniform float cloudy = 0.0;
uniform float forehead = 0.0;
uniform float brows = 0.0;
uniform float sock = 0.0;
uniform vec2 paw = vec2(0.76, 0.93);
uniform float paw_lift = 0.0;
uniform vec4 body_rect = vec4(0.27, 0.30, 0.46, 0.37);
uniform float sweater = 0.0;
uniform vec4 knit_color : source_color = vec4(0.55, 0.62, 0.78, 1.0);
varying vec4 item_tint;

float spot(vec2 p, vec2 c, vec2 radius) {
	vec2 d = (p - c) / radius;
	return exp(-dot(d, d) * 2.2);
}

void vertex() {
	item_tint = COLOR;
	float tw = spot(UV, tail, tail_radius);
	// A compact mask and fixed hinge keep the rump and tail root planted.
	float reach = max(dot(tail - tail_base, tail_axis), 0.001);
	float hinge = smoothstep(0.55, 1.0, dot(UV - tail_base, tail_axis) / reach);
	float edge = 1.0 - smoothstep(0.65, 1.0, length((UV - tail) / tail_radius));
	float angle = clamp(sin(tail_phase) * wag * 0.018, -0.05, 0.05);
	vec2 v = (UV - tail_base) * art_size;
	vec2 swung = vec2(cos(angle) * v.x - sin(angle) * v.y, sin(angle) * v.x + cos(angle) * v.y);
	VERTEX += (swung - v) * hinge * edge;
	VERTEX -= (UV - tail) * art_size * tw * tight * 0.23;
	float cw = spot(UV, chest, vec2(0.30, 0.26)) * (1.0 - smoothstep(0.76, 0.96, UV.y));
	VERTEX.y -= sin(clock * 1.6) * breath * cw;
	VERTEX.x += sin(clock * 28.0) * fear * cw * 0.7;
	float legs = smoothstep(0.58, 0.90, UV.y);
	VERTEX.x += sin(phase + (UV.x < 0.50 ? 3.14159 : 0.0)) * stride * legs;
	VERTEX.y -= paw_lift * spot(UV, paw, vec2(0.10, 0.19));
	// Bend only the upper ear. A bounded shear keeps its root and silhouette
	// intact; rotating through a Gaussian used to collapse neighbouring vertices.
	float tip = clamp((ear_base.y - UV.y) / max(ear_base.y - ear.y, 0.001), 0.0, 1.0);
	float side = (UV.x - ear.x) / ear_radius.x;
	float bend = fold * tip * tip * exp(-side * side * 2.2);
	VERTEX += vec2(ear_radius.x * 0.22, ear_radius.y * 0.10) * art_size * bend;
}

vec2 source_uv(vec2 uv) {
	return vec2(native_left ? 1.0 - uv.x : uv.x, uv.y);
}

void fragment() {
	vec4 original = texture(TEXTURE, source_uv(UV));
	vec3 color = original.rgb;
	float ea = spot(UV, eye_a, eye_radius);
	float eb = spot(UV, eye_b, eye_radius);
	float eyes = max(ea, eb);
	float lids = max(1.0 - smoothstep(0.50, 1.35, length((UV - eye_a) / eye_radius)), 1.0 - smoothstep(0.50, 1.35, length((UV - eye_b) / eye_radius)));
	vec2 closest = ea > eb ? eye_a : eye_b;
	vec2 normal = vec2(-eye_axis.y, eye_axis.x);
	vec3 lid = texture(TEXTURE, source_uv(closest - normal * eye_radius.y * 1.7)).rgb;
	float line = 1.0 - smoothstep(0.12, 0.42, abs(dot(UV - closest, normal) / eye_radius.y));
	color = mix(color, mix(lid, vec3(0.16, 0.12, 0.10), line * 0.85), lids * blink);
	color = mix(color, vec3(0.78, 0.84, 0.87), eyes * cloudy * 0.65 * (1.0 - blink));
	vec2 mid = (eye_a + eye_b) * 0.5;
	float white_dot = spot(UV, mid - normal * 0.075, vec2(0.022, 0.030));
	color = mix(color, mix(color, vec3(0.99, 0.96, 0.87), 0.85), white_dot * forehead);
	float brow = max(spot(UV, eye_a - normal * 0.052, vec2(0.027, 0.016)), spot(UV, eye_b - normal * 0.052, vec2(0.027, 0.016)));
	color = mix(color, vec3(0.96, 0.88, 0.73), brow * brows * 0.80);
	float paw_mask = spot(UV, paw, vec2(0.047, 0.07));
	color = mix(color, mix(color, vec3(0.98, 0.95, 0.87), 0.90), paw_mask * sock);
	vec2 bp = (UV - body_rect.xy) / body_rect.zw;
	float cloth = smoothstep(0.0, 0.10, bp.x) * (1.0 - smoothstep(0.90, 1.0, bp.x)) * smoothstep(0.0, 0.14, bp.y) * (1.0 - smoothstep(0.86, 1.0, bp.y));
	float grain = dot(original.rgb, vec3(0.299, 0.587, 0.114));
	float rib = 0.95 + 0.05 * sin(UV.x * 240.0);
	color = mix(color, knit_color.rgb * (0.68 + grain * 0.42) * rib, cloth * sweater * 0.86);
	COLOR = item_tint * vec4(color, original.a);
}
