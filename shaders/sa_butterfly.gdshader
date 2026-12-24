shader_type canvas_item;
render_mode blend_premul_alpha;
// 사임당 큰 나비 (SaButterflyFx, 28): 사임당의 나비 그림을 몸통에서 날개 끝으로 붓이 그어 나가듯 드러낸다 (먹 선 먼저, 색은 뒤따라 번짐).
// 날개는 그물을 접고 펴서 움직인다. mark = 1이면 땅에 찍힌 나비 모양 먹 자국 (번져 있다가 날개 끝부터 마름).
// 그물: UV = 그림 자리 (가운데 0.5 = 몸통).

uniform sampler2D tex : filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float size = 180.0;    // 날개 편 폭 px
uniform float paint = 1.0;     // 0 → 1 그어진 몫
uniform float flap = 0.0;      // 날개 접힘 (라디안, 0 = 활짝)
uniform float dive = 0.0;      // 1 = 내리꽂히는 모양 (좁고 길게)
uniform float flash = 0.0;
uniform float gone = 0.0;      // 0 → 1 마름
uniform float mark = 0.0;
uniform float seed = 0.0;
uniform vec4 light : source_color = vec4(0.93, 0.84, 1.0, 1.0);
uniform vec4 ink : source_color = vec4(0.07, 0.03, 0.11, 1.0);
uniform vec4 stain : source_color = vec4(0.27, 0.12, 0.38, 1.0);

float sm(float a, float b, float x) {
	float t = clamp((x - a) / (abs(b - a) < 0.00001 ? 0.00001 : b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void vertex() {
	vec2 p = UV - vec2(0.5);
	float wing = abs(p.x);
	float open = cos(flap);
	p.x *= mix(open, 0.2, dive);
	p.y -= wing * sin(flap) * 0.55 * (1.0 - dive);      // 접힐수록 날개 끝이 위로
	p.y += wing * dive * -0.9;                           // 꽂힐 때 날개가 뒤(위)로 젖혀짐
	p.y *= mix(1.0, 1.35, dive);
	VERTEX = p * size * mix(vec2(1.0), vec2(1.0, 0.62), mark);
}

void fragment() {
	vec2 px = vec2(length(dFdx(UV)), length(dFdy(UV))) * 0.27;   // 그림을 줄여 그릴 때 거칠지 않게 네 점을 고른다 (그림에 작은 판이 없다)
	vec4 a0 = texture(tex, UV + px);
	vec4 a1 = texture(tex, UV - px);
	vec4 a2 = texture(tex, UV + vec2(px.x, -px.y));
	vec4 a3 = texture(tex, UV + vec2(-px.x, px.y));
	float cover = (a0.a + a1.a + a2.a + a3.a) * 0.25;
	vec4 t = vec4((a0.rgb * a0.a + a1.rgb * a1.a + a2.rgb * a2.a + a3.rgb * a3.a) / max(cover * 4.0, 0.001), cover);
	vec2 p = UV - vec2(0.5, 0.5);
	float n = texture(noise_tex, UV * 0.5 + seed).r;
	float hair = texture(noise_tex, vec2(atan(p.y, p.x) * 0.9 + seed, length(p) * 0.35)).r;   // 몸통에서 뻗는 붓결
	float d = length(p * vec2(1.0, 1.05)) * 1.75 + (hair - 0.5) * 0.34;                        // 0 = 몸통, 1 ≈ 날개 끝
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float dark = sm(0.34, 0.12, lum);
	float r = paint * 1.6;
	float line = sm(r + 0.02, r - 0.05, d) * dark;               // 먹 선이 앞서고
	float fill = sm(r - 0.24, r - 0.42, d);                      // 색이 뒤따라 번진다
	float a = t.a * max(line, fill);
	vec3 col = t.rgb;
	float wet = sm(r - 0.56, r - 0.26, d) * fill;                // 막 번진 자리는 젖어 진하다
	col = mix(col, col * 0.62 + stain.rgb * 0.18, wet * 0.6 * (1.0 - sm(0.9, 1.0, paint)));
	col = mix(col, light.rgb, flash * 0.75);
	float dry = sm(gone * 1.35 - 0.2, gone * 1.35 + 0.1, n * 0.6 + (1.0 - d) * 0.45 + 0.2);
	if (mark > 0.5) {
		float blot = t.a * sm(1.25, 0.7, d + (n - 0.5) * 0.7);
		float vein = sm(0.5, 0.3, lum);
		col = mix(stain.rgb, ink.rgb, 0.35 + 0.6 * vein);
		a = blot * mix(0.5, 0.86, vein);
	}
	a *= dry;
	COLOR = vec4(col * a, a);
}
