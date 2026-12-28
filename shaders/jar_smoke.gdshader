shader_type canvas_item;
render_mode blend_premul_alpha;
// 항아리가 터진 뒤 낮게 깔리는 짙은 잿빛 연기 (PowderJarFx, 30): 덩이마다 바닥을 따라 밀려나며 부풀고, 뜯기며 곧 옅어진다. 높이 뜨지 않는다.
// 그물 (PowderJarMesh.smoke) 단위 = 판정 반지름. UV = 덩이 네모 -1·1. COLOR: r = 방향, g = 멀리, b = 크기, a = 늦음.
// 무늬는 시마즈 화약 연기와 같은 것 (PowderSmoke.pattern: r = 덩이 높이, g = 빛을 보는 정도).

uniform sampler2D puff_tex : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float life = 0.95;
uniform float seed = 0.0;
uniform float core = 0.0;  // 가운데 덩이부터 일찍 솟는다 (33 화약통)
uniform float thick = 0.8;
uniform vec4 dark : source_color = vec4(0.13, 0.12, 0.12, 1.0);
uniform vec4 light : source_color = vec4(0.44, 0.42, 0.41, 1.0);
uniform vec4 fire : source_color = vec4(0.89, 0.42, 0.12, 1.0);

varying vec2 q;
varying flat vec4 c0;
varying flat float t;

void vertex() {
	c0 = COLOR;
	q = UV;
	t = clamp((age - c0.a * 0.10) / (life - c0.a * 0.10), 0.0, 1.0);
	float go = 1.0 - exp(-t * 3.4);
	vec2 dir = vec2(cos(c0.r * TAU), sin(c0.r * TAU) * 0.8);
	vec2 mid = dir * mix(0.20, 0.80, c0.g) * mix(0.35, 1.0, go) - vec2(0.0, 0.05 + 0.20 * go);
	float r = mix(0.26, 0.44, c0.b) * mix(0.65, 1.35, go);
	VERTEX = mid + UV * r * vec2(1.25, 0.82);
}

void fragment() {
	vec2 g = textureLod(puff_tex, q * 0.17 + vec2(c0.r * 5.0, c0.g * 3.0) + seed + vec2(0.0, t * 0.10), 0.0).rg;
	float r = length(q);
	float body = 1.0 - r + (g.r - 0.55) * 0.9 - smoothstep(0.25, 1.0, t) * 0.75;
	float a = smoothstep(0.02, 0.40, body) * (1.0 - smoothstep(0.55, 0.98, r)) * thick * mix(smoothstep(0.12, 0.40, t), smoothstep(0.02 + 0.22 * c0.g * c0.g, 0.08 + 0.36 * c0.g * c0.g, t), core) * (1.0 - smoothstep(0.42, 1.0, t));
	vec3 c = mix(dark.rgb, light.rgb, clamp(g.g * 0.9 - 0.05 - q.y * 0.28, 0.0, 1.0));
	c = mix(c, fire.rgb, (1.0 - smoothstep(0.0, 0.38, t)) * smoothstep(0.35, 0.8, g.g + q.y * 0.3) * mix(0.7, 0.45, core));
	COLOR = vec4(c * a, a);
}
