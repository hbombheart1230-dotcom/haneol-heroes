shader_type canvas_item;
// 독풀 (VenomGrass, 27 죽림공): 포기 전부가 그물 하나. 싹이 돋고, 자라 뾰족해지고, 바람에 흔들리고, 베이면 윗동이 날아가며 스러진다.
// COLOR = (포기 번호/255, 높이, 가로 자리, 몫 0 얼룩·0.5 밑동·1 윗동), UV = 뿌리 자리.
#include "res://shaders/flow_common.gdshaderinc"

uniform vec4 tuft[64];  // 자리 x·y, 돋는 때, 베인 때 (-1 = 서 있음)
uniform float t = 0.0;
uniform float sprout = 0.5;
uniform float dry_k = 0.0;

varying vec4 v;     // 높이, 가로 자리, 몫, 보임
varying vec2 at;
varying float grown;

void vertex() {
	int id = int(round(COLOR.r * 255.0));
	vec4 f = tuft[id];
	float h = COLOR.g;
	float part = COLOR.a;
	float age = t - f.z;
	float up = clamp((age - sprout) / 0.16, 0.0, 1.0);
	grown = up;
	float g = 0.3 * smoothstep(0.0, 0.2, age) + 0.7 * up * (1.0 + 0.35 * sin(up * 3.1416));
	g *= 1.0 - dry_k * dry_k;
	float c = f.w < 0.0 ? 0.0 : max(t - f.w, 0.0);
	float seen = step(0.0, age);
	vec2 rel = VERTEX - UV;
	float rnd = fract(sin(dot(UV, vec2(12.99, 78.23))) * 437.58);
	if (part < 0.25) {
		rel *= smoothstep(0.0, 0.45, age);
		seen *= (1.0 - smoothstep(0.0, 0.35, c)) * (1.0 - dry_k);
	} else {
		rel *= vec2(mix(0.75, 1.0, g), g);
		rel.x += sin(t * 2.7 + UV.x * 0.03 + UV.y * 0.02) * h * h * 7.0 * g;
		if (part > 0.75 && c > 0.0) {
			// 윗동: 튀어 올라 돌며 떨어진다
			vec2 piv = vec2(0.0, -26.0);
			float a = c * (rnd - 0.5) * 16.0;
			rel = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (rel - piv) + piv;
			rel += vec2((rnd - 0.5) * 260.0, -150.0 - 120.0 * fract(rnd * 7.0)) * c + vec2(0.0, 620.0) * c * c;
			seen *= 1.0 - smoothstep(0.22, 0.42, c);
		} else if (c > 0.0) {
			seen *= 1.0 - smoothstep(0.12, 0.3, c);
		}
	}
	VERTEX = UV + rel;
	at = VERTEX;
	v = vec4(h, COLOR.b, part, seen);
}

void fragment() {
	float g = n(at / 210.0 + seed);
	vec4 o;
	if (v.z < 0.25) {
		// 발밑 얼룩: 축축한 짙은 풀물, 다 자라면 진해진다
		float a = (1.0 - smoothstep(0.45, 1.0, v.y + (g - 0.5) * 0.7)) * mix(0.28, 0.55, grown);
		o = vec4(mix(ink_col.rgb, deep_col.rgb, 0.35 * g), a);
		// 끈끈한 독물 방울 테
		float e = v.y + (g - 0.5) * 0.5;
		o = over(o, core_col.rgb, smoothstep(0.56, 0.64, e) * (1.0 - smoothstep(0.68, 0.76, e)) * smoothstep(0.42, 0.6, n(at / 60.0 + seed)) * grown * 0.8);
	} else {
		float side = abs(v.y - 0.5) * 2.0;
		vec3 col = mix(deep_col.rgb, body_col.rgb, smoothstep(0.1, 0.6, v.x + (g - 0.5) * 0.4));
		col = mix(col, core_col.rgb, smoothstep(0.38, 0.8, v.x) * mix(0.2, 1.0, grown));
		col = mix(col, hot_col.rgb, (1.0 - smoothstep(0.05, 0.3, side)) * (0.25 + 0.5 * v.x));
		col = mix(col, ink_col.rgb, smoothstep(0.5, 0.78, side) * (1.0 - 0.35 * v.x));
		o = vec4(col, 1.0);
	}
	o.a *= v.w;
	COLOR = o;
}
