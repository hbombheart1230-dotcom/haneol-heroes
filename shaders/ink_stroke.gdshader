shader_type canvas_item;
// 붓 획이 그어지듯 (시험 12-16 안 가, StrokeReveal): 한 장 그림을 '커지며 옅어지는 정지 그림' 대신
// 획 방향(UV 축)을 따라 먹이 칠해지고(draw-on) → 머문 뒤 → 마른 붓처럼 얇은 곳부터 갉아져 사라진다(erode).
// 진행은 노드마다 uniform (StrokeReveal.update가 매 프레임). 그림·잡음은 있는 것 (InkNoise).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 ink : source_color = vec4(0.06, 0.08, 0.11, 1.0);
// 0~1: 획 앞머리가 간 몫 (1 = 다 칠함).
uniform float reveal = 1.0;
// 0~1: 마름 (1 = 다 갉아짐).
uniform float erode = 0.0;
// 획 방향 (UV): (1,0) = 왼→오른. 앞머리 가장자리 폭·잡음 흔들림.
uniform vec2 axis = vec2(1.0, 0.0);
uniform float soft = 0.12;
uniform float jitter = 0.18;
// 앞머리의 젖은 먹 (앞머리 띠가 먹빛으로 짙다).
uniform float front_ink = 0.45;
uniform float noise_uv = 2.3;
// 띠 꼬리 쪽(UV 축 작은 쪽)이 먼저 마르는 몫 (용 몸처럼 길 따라 흐르는 띠).
uniform float tail_dry = 0.0;
// 마름 세기: 1이면 잡음 높은 곳만, 2면 끝에 거의 다 갉아진다 (그림이 대부분 불투명이라 1보다 커야 보인다).
uniform float erode_gain = 2.0;
// 그리는 차례 (사임당 12-16): 0 = 모두 함께. 0보다 크면 짙은 먹 선(윤곽) 먼저, 색(날개·몸) 다음, 밝은 빛 마지막 — 픽셀마다 앞머리가 늦게 온다.
uniform float paint = 0.0;
// --- 띠 붓결 (12-17 순신 칼끝 파도, fx_methods_research '셰이더 층'). 모두 0이면 예전 그대로. ---
// 흰 물마루: 띠 가장자리(UV.y 0 쪽) 몫 폭, 색, 거품 끊김 문턱 (잡음이 넘는 곳만 흰 거품).
uniform float crest_w = 0.0;
uniform vec4 crest_color : source_color = vec4(1.0);
uniform float crest_break = 0.5;
// 끊어 치기: 잡음 흔들림을 초당 몇 번만 바꾼다 (12 = 'on twos'). 0 = 끔.
uniform float step_fps = 0.0;
// 선 떨림: 끊어 친 박자마다 UV를 잡음으로 흔드는 세기 (끓는 선). 0 = 끔.
uniform float boil = 0.0;
// 마르며 사라짐: 1이면 정점 알파가 줄 때 그냥 옅어지지 않고 잡음 낮은 곳부터 끊겨 사라진다. 0 = 끔.
uniform float dissolve = 0.0;
// --- 세 색 (12-23 사용자 '너무 시커멓지 않니'): 몸 = 원소색, 테·마르는 끝 = 가는 먹, 밝은 결 한 줄. body_col.a 0 = 끔 (그림 색 그대로). ---
uniform vec4 body_col : source_color = vec4(0.0);
uniform vec4 rim_col : source_color = vec4(0.07, 0.08, 0.1, 1.0);
uniform vec4 light_col : source_color = vec4(1.0);
// 그림 결은 그대로, 색만 밝기로 띠에서 찾는다 (ElementStrokeData.tone, 12-28).
uniform bool use_tone = false;
uniform sampler2D tone_tex : source_color, repeat_disable, filter_linear;
// 색 띠를 쓸 때만 (한산 은빛 39): 속이 비치지 않게 (0 = 그대로), 마르면서 빛줄기가 꼬리부터 식는 몫 (0 = 그대로).
uniform vec3 tone_range = vec3(0.0, 1.0, 1.0);  // 그림의 낮은 값·높은 값·굽이 → 띠의 0~1
uniform float tone_solid = 0.0;
uniform float tone_dim = 0.0;
// 테 두께 (그림 px), 밝은 결 문턱 (낮을수록 많다).
uniform float rim_px = 9.0;
uniform float light_cut = 0.62;

// --- 가닥마다 색표 (12-27 해룡참 많이: 마리마다 흰·남·쪽빛·먹남색). 1이면 UV.y의 정수 몫 = 가닥 번호 (0은 그림 그대로, 1~3은 어둡/밝은 색으로 다시 칠함; 결은 그림 밝기에서). 0 = 끔. ---
uniform float strands = 0.0;
uniform vec4 pal_d1; uniform vec4 pal_l1; uniform vec2 pal_c1;
uniform vec4 pal_d2; uniform vec4 pal_l2; uniform vec2 pal_c2;
uniform vec4 pal_d3; uniform vec4 pal_l3; uniform vec2 pal_c3;
// 무는 용 (38): 가닥마다의 색에서 bite_k만큼 이 세 색으로 (어두운 획 · 몸 · 흰 갈기, 경계는 그림 밝기) + 바깥 윤곽. 0 = 끔.
uniform float bite_k = 0.0;
uniform vec4 bite_dark; uniform vec4 bite_mid; uniform vec4 bite_light; uniform vec4 bite_rim; uniform vec4 bite_cut;

// --- 폭이 바뀌는 띠 (12-28 와키 필살 톱니): 1이면 UV.y = 폭 번호(정수) + 폭 위치 × 0.5. 마디 네모를 세모 둘로 나누면 폭이 줄 때 두 세모의 그림 결이
// 다른 쪽을 봐 가장자리가 톱니로 꺾인다 → 폭을 무게로 싣고 픽셀에서 나눠 곧게 편다 (점·그리기 수 그대로). 0 = 끔. ---
uniform float taper = 0.0;

// --- 어두운 바닥의 금 (12-29 뇌진격 많은 진동): 금의 한쪽 가장자리만 이 색으로 얇게 비춘다 (그림 px, 붓처럼 끊긴다). 0 = 끔. ---
uniform float lip_px = 0.0;
uniform vec4 lip_col : source_color = vec4(1.0);

varying vec4 vcol;
varying vec3 wuv;

void vertex() {
	vcol = COLOR;
	float wq = max(floor(UV.y), 1.0);
	wuv = taper > 0.5 ? vec3(vec2(UV.x, (UV.y - floor(UV.y)) * 2.0) * wq, wq) : vec3(UV, 1.0);
}

void fragment() {
	vec4 c = COLOR;  // 그림 × 정점 색 (modulate)
	vec2 at = UV;
	if (taper > 0.5) {
		at = wuv.xy / wuv.z;
		c = texture(TEXTURE, at) * vcol;
	}
	vec2 uv = at;
	if (strands > 0.5) {  // UV.y = 번호 + 0.01 + 0.98 × 폭 위치
		float sid = floor(UV.y);
		uv.y = clamp((UV.y - sid - 0.01) / 0.98, 0.0, 1.0);
		vec4 t = texture(TEXTURE, uv);
		vec3 dk = vec3(0.0); vec3 lt = vec3(1.0); vec2 cc = vec2(0.0, 1.0);
		if (sid > 2.5) { dk = pal_d3.rgb; lt = pal_l3.rgb; cc = pal_c3; }
		else if (sid > 1.5) { dk = pal_d2.rgb; lt = pal_l2.rgb; cc = pal_c2; }
		else if (sid > 0.5) { dk = pal_d1.rgb; lt = pal_l1.rgb; cc = pal_c1; }
		vec3 rgb = t.rgb;
		float lm = dot(t.rgb, vec3(0.333));
		if (sid > 0.5) {
			rgb = mix(dk, lt, smoothstep(cc.x, cc.y, lm));
			if (sid < 1.5) {  // 흰 물보라 몸: 밝은 바닥에서 묻히지 않게 남색 가는 테
				vec2 px = TEXTURE_PIXEL_SIZE * 4.0;
				float inn = min(min(texture(TEXTURE, uv + vec2(px.x, 0.0)).a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a),
					min(texture(TEXTURE, uv + vec2(0.0, px.y)).a, texture(TEXTURE, uv - vec2(0.0, px.y)).a));
				rgb = mix(rgb, vec3(0.05, 0.12, 0.38), (1.0 - smoothstep(0.2, 0.8, inn)) * 0.9);
			}
		}
		if (bite_k > 0.0) {
			vec3 to = mix(mix(bite_dark.rgb, bite_mid.rgb, smoothstep(bite_cut.x, bite_cut.y, lm)), bite_light.rgb, smoothstep(bite_cut.z, bite_cut.w, lm));
			vec2 px = TEXTURE_PIXEL_SIZE * 3.0;
			float inn = min(min(texture(TEXTURE, uv + vec2(px.x, 0.0)).a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a),
				min(texture(TEXTURE, uv + vec2(0.0, px.y)).a, texture(TEXTURE, uv - vec2(0.0, px.y)).a));
			rgb = mix(rgb, mix(to, bite_rim.rgb, (1.0 - smoothstep(0.2, 0.8, inn)) * bite_rim.a), bite_k);
			if (TEXTURE_PIXEL_SIZE.y > TEXTURE_PIXEL_SIZE.x * 3.0) {  // 길쭉한 몸 그림만 (옅게 깐 머리 테는 그대로): 꼬리 끝은 붓결대로 풀린다 (정점 알파 = 문턱)
				float hair = texture(noise_tex, vec2(uv.x * 0.9, uv.y * 5.0)).r * 0.8;
				t.a *= mix(1.0, smoothstep(hair, hair + 0.15, vcol.a), bite_k);
			}
		}
		c = vec4(rgb * vcol.rgb, t.a * vcol.a);
	}
	float tq = step_fps > 0.0 ? floor(TIME * step_fps) / step_fps : 0.0;
	if (boil > 0.0) {  // 끓는 선: 박자마다 다른 잡음으로 그림을 살짝 흔들어 다시 읽는다
		uv += (texture(noise_tex, at * 1.7 + vec2(tq * 0.37, tq * 0.61)).rg - 0.5) * boil;
		c = texture(TEXTURE, uv) * vcol;
	}
	if (dissolve > 0.0) {  // 마르며 사라짐: 정점 알파를 문턱으로
		float dn = texture(noise_tex, uv * noise_uv * 1.3 + vec2(tq * 0.2)).r;
		c.a = texture(TEXTURE, uv).a * smoothstep(dn * dissolve, dn * dissolve + 0.15, vcol.a);
	}
	if (crest_w > 0.0) {  // 흰 물마루: 가장자리 그라디언트 × 거품 잡음
		float e = 1.0 - smoothstep(crest_w * 0.3, crest_w, uv.y);
		float fn = texture(noise_tex, vec2(uv.x * 6.0 + tq * 0.5, uv.y * 1.5)).r;
		float foam = e * smoothstep(crest_break - 0.06, crest_break + 0.06, fn);
		c.rgb = mix(c.rgb, crest_color.rgb, foam * crest_color.a);
		c.a = max(c.a, foam * vcol.a);
	}
	if (use_tone) {
		float cool = 1.0 - tone_dim * clamp(erode * (2.0 - at.x), 0.0, 1.0);
		float tl = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		tl = pow(clamp((tl - tone_range.x) / (tone_range.y - tone_range.x), 0.0, 1.0), tone_range.z);
		c.rgb = texture(tone_tex, vec2(tl * cool, 0.5)).rgb;
		c.a = mix(c.a, smoothstep(0.15, 0.6, c.a), tone_solid);
	}
	if (body_col.a > 0.0) {  // 그림은 꼴·농담만 빌리고 색은 셋으로 다시 칠한다
		float lum = clamp(dot(c.rgb, vec3(0.333)) * 2.0, 0.0, 1.0);
		float hair = texture(noise_tex, vec2(uv.x * 0.9, uv.y * 5.0)).r;
		vec3 col = body_col.rgb * mix(0.62, 1.12, smoothstep(0.0, 0.55, lum * 0.7 + texture(noise_tex, vec2(uv.x * 0.5, uv.y * 1.3)).r * 0.35));
		col = mix(col, light_col.rgb, smoothstep(light_cut, light_cut + 0.16, hair * 0.55 + lum * 0.5) * light_col.a);
		vec2 px = TEXTURE_PIXEL_SIZE * rim_px;
		float inner = min(min(texture(TEXTURE, uv + vec2(px.x, 0.0)).a, texture(TEXTURE, uv - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, uv + vec2(0.0, px.y)).a, texture(TEXTURE, uv - vec2(0.0, px.y)).a));
		float edge = (1.0 - smoothstep(0.15, 0.6, inner)) * smoothstep(0.38, 0.58, texture(noise_tex, uv * vec2(0.9, 0.5) + 0.37).r);  // 길게 끊긴 먹 (잦게 끊으면 바느질 자국처럼 보였다)
		c.rgb = mix(col, rim_col.rgb, edge * rim_col.a);
	}
	if (lip_px > 0.0 && TEXTURE_PIXEL_SIZE.y > TEXTURE_PIXEL_SIZE.x * 3.0) {  // 길쭉한 금 그림만 (같은 재질로 그리는 가운데 자국은 그대로), 끝으로 갈수록 얇다
		float over = texture(TEXTURE, uv - vec2(0.0, TEXTURE_PIXEL_SIZE.y * lip_px * mix(1.0, 0.5, uv.x))).a;
		c.rgb = mix(c.rgb, lip_col.rgb, (1.0 - smoothstep(0.15, 0.6, over)) * smoothstep(0.3, 0.46, texture(noise_tex, uv * vec2(0.9, 0.5) + 0.37).r) * lip_col.a);
	}
	float n = texture(noise_tex, uv * noise_uv).r;
	float u = clamp(dot(at - vec2(0.5), normalize(axis)) + 0.5, 0.0, 1.0);
	float rv = reveal;
	if (paint > 0.0) {
		float rank = smoothstep(0.08, 0.75, dot(c.rgb, vec3(0.299, 0.587, 0.114)));
		rv = clamp((reveal - rank * paint) / max(1.0 - paint, 0.001), 0.0, 1.0);
	}
	float front = rv * (1.0 + soft) + (n - 0.5) * jitter;
	float shown = 1.0 - smoothstep(front - soft, front, u);
	float wet = smoothstep(front - soft * 2.5, front - soft * 0.3, u) * shown * (1.0 - step(0.999, rv));
	c.rgb = mix(c.rgb, ink.rgb, wet * front_ink);
	// 마름: 반투명(얇은 붓)과 잡음 낮은 곳부터. 꼬리 쪽은 tail_dry만큼 먼저.
	float thr = clamp(erode * erode_gain + tail_dry * (1.0 - u), 0.0, erode_gain + 0.2);
	float keep = smoothstep(thr * n, thr * n + 0.08, c.a);
	c.a *= shown * keep;
	COLOR = c;
}
