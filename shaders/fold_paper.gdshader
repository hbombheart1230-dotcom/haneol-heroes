shader_type canvas_item;
// 접히는 종이 면 (FoldPaper): 밝기는 마디마다 면의 기울기로 이미 정점 색에 있고, 여기선 종이 결과 물들임, 접힌 선의 그늘을 픽셀마다.
// UV.x = 길이 (한지 결이 되풀이), UV.y = 접힌 선 0 → 가장자리 1. 화면 읽기 없음 (gl_compatibility).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float crease = 0.5;  // 접힌 선 그늘 세기
uniform float fold = 0.0;  // 접힌 정도 0~1: 접힐수록 그늘이 좁고 짙다
uniform vec4 ink : source_color = vec4(0.08, 0.08, 0.075, 1.0);
uniform float crumple = 0.0;  // 구겨진 정도 0~1 (맞부딪친 뒤)
uniform float flash = 0.0;  // 맞부딪친 틀에 종이가 한 번 밝다

// 바닥 그림이 종이에 비쳐 함께 접힌다 (30): 종이가 누웠을 때의 전장 자리로 지도 그림을 읽는다. floor_mix 0 = 빈 종이.
uniform sampler2D map_tex : filter_linear;
uniform float floor_mix = 0.0;
uniform vec4 map_rect = vec4(0.0, 0.0, 1.0, 1.0);  // 자리, 크기 (px)
uniform vec2 origin = vec2(0.0);  // 접힌 선의 처음 끝 (전장 px)
uniform vec2 along = vec2(1.0, 0.0);
uniform vec2 outward = vec2(0.0, 1.0);
uniform float half_px = 110.0;
uniform float value_mult = 1.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float pivot = 0.3;
uniform vec4 shadow_tint : source_color = vec4(1.0);
uniform vec4 light_tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform float tint_split = 0.3;

void fragment() {
	float fine = texture(noise_tex, UV * vec2(5.0, 1.6)).r;
	float stain = texture(noise_tex, UV * vec2(0.7, 0.5) + 0.37).r;
	vec3 page = vec3(1.0);
	if (floor_mix > 0.0) {
		vec2 at = origin + along * UV.x * 2.0 * half_px + outward * UV.y * half_px;
		vec3 f = texture(map_tex, (at - map_rect.xy) / map_rect.zw).rgb;
		f = mix(vec3(dot(f, vec3(0.2126, 0.7152, 0.0722))), f, saturation) * value_mult;
		f = max((f - pivot) * contrast + pivot, vec3(0.0));
		float y = dot(f, vec3(0.2126, 0.7152, 0.0722));  // 바닥(floor_grade)과 같은 물들임
		vec3 tint = mix(shadow_tint.rgb, light_tint.rgb, smoothstep(tint_split * 0.4, tint_split * 1.8, y));
		f = mix(f, tint * (y / max(dot(tint, vec3(0.2126, 0.7152, 0.0722)), 0.02)), tint_mix);
		page = mix(vec3(1.0), clamp(f * 1.12, 0.0, 1.0), floor_mix);
	}
	vec3 c = COLOR.rgb * page * (0.93 + 0.12 * fine) * (0.9 + 0.16 * stain);
	if (crumple > 0.0) {  // 구김: 꺾인 줄마다 한쪽은 그늘, 한쪽은 밝게
		float n = texture(noise_tex, UV * vec2(0.85, 0.42) + 0.11).r - 0.5;
		float m = texture(noise_tex, UV * vec2(1.9, 0.8) + 0.63).r - 0.5;
		float fold_a = n / 0.035;
		float fold_b = m / 0.045;
		float dent = exp(-fold_a * fold_a) * sign(fold_a) + 0.6 * exp(-fold_b * fold_b) * sign(fold_b);
		c *= 1.0 + crumple * (0.30 * dent + 0.35 * n);
	}
	c = mix(c, vec3(1.0, 0.98, 0.93), flash * 0.75);
	float near = exp(-UV.y * mix(5.0, 16.0, fold));
	c *= 1.0 - crease * near * mix(0.55, 1.0, fold);
	float worn = smoothstep(0.94, 1.0, UV.y + (fine - 0.5) * 0.12);  // 닳은 가장자리에 밴 먹
	c = mix(c, ink.rgb, worn * 0.75);
	COLOR = vec4(c, COLOR.a);
}
