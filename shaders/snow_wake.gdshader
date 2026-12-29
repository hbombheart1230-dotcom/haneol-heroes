shader_type canvas_item;
// 갈아엎인 눈 (SnowWake, 33 갈다합 왕복 돌진). 흙(stampede.gdshader)과 달리 말려 솟지 않는다: 낮게 깔린 눈발이 길게 뒤로 풀리고, 가루가 떠서 늦게 가라앉고, 갈린 길은 푸른 그늘로 남는다.
// lane: 삼각형 묶음 — COLOR = (삭은 몫, 빛 받는 몫, 0 갈린 길 · 1 밀린 둑에서 꽉 찬 몫의 반만큼 안쪽, 길은 발밑 끝 흐림 · 둑은 시작에서 자란 몫), UV = (길이 px, 가로: 길 -1..1 · 둑 안 0..밖 1).
// 아니면 MultiMesh: 꼭짓점 x = 가로 -1..1 + 4 × 부분 (1 눈발 · 3~5 가루), y = 0 몸 쪽 → 1 꼬리. INSTANCE_CUSTOM = (난 때, 길이 px, 크기, 씨) · COLOR = (가는 쪽 각/한 바퀴, 씨 (0.5 아래 = 왼쪽), 씨, 1).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.93, 0.96, 0.98, 1.0);
uniform vec4 body : source_color = vec4(0.78, 0.86, 0.92, 1.0);
uniform vec4 deep : source_color = vec4(0.47, 0.6, 0.73, 1.0);
uniform vec4 ink : source_color = vec4(0.23, 0.34, 0.48, 1.0);
uniform vec4 bare : source_color = vec4(0.0);  // 알파 > 0: 가운데는 젖은 땅이 드러나고 발굽 두 줄이 파인 길 (말 탄 중장 35). 0 = 갈다합 눈길 그대로
uniform bool groove = false;
uniform vec2 due = vec2(-99.0);

varying flat vec4 k;  // 부분, 씨, 지난 초, 삭은 몫
varying vec2 q;

void vertex() {
	if (groove) {
		k = vec4(0.0);
		q = vec2(UV.y, UV.x);
	} else {
		float part = floor((VERTEX.x + 2.0) / 4.0);
		float v = VERTEX.x - part * 4.0;
		float u = VERTEX.y;
		float px = INSTANCE_CUSTOM.y;
		float s = INSTANCE_CUSTOM.w;
		float age = -(due.y + INSTANCE_CUSTOM.x);
		vec2 go = vec2(cos(COLOR.r * TAU), sin(COLOR.r * TAU));
		vec2 side = vec2(-go.y, go.x) * (COLOR.g < 0.5 ? -1.0 : 1.0) * vec2(1.0, 0.7);  // 누운 땅
		vec2 pos = vec2(0.0);
		float gone;
		if (part < 2.5) {  // 눈발: 몸이 간 쪽으로 밀려 흐르며 (멈추듯 느려진다) 뒤로 길게 풀리고, 꼬리일수록 옆으로 벌어진다
			float life = 0.85 + 0.35 * COLOR.b;
			gone = clamp((age - 0.18) / (life - 0.18), 0.0, 1.0);
			float run = 1.0 - exp(-max(age, 0.0) * 5.5);
			float len = px * (0.35 + 0.55 * run);  // 꼬리는 난 자리 뒤로 거의 안 나간다 (불길 뿔로 읽혔다)
			float open = 0.06 + 0.26 * run;
			vec2 c = go * px * 0.95 * run - go * len * u + side * px * (0.10 + open * (0.25 + 0.75 * u * u));
			c += side * 7.0 * sin(u * 5.0 + s * 30.0 - age * 3.0) * u;
			vec2 along = normalize(-go * len + side * px * open * 1.5 * u + vec2(0.0001, 0.0));
			vec2 n = vec2(-along.y, along.x);
			float w = px * 0.27 * INSTANCE_CUSTOM.z * (0.5 + 0.9 * run) * sqrt(max(sin(3.14159 * clamp(0.05 + 0.92 * u, 0.0, 1.0)), 0.0));
			pos = c + n * v * w - vec2(0.0, 9.0 * run);
			gone = age > 0.0 && age < life ? gone : 1.0;
		} else {  // 가루: 튀어 오르지 않고 떠서 흔들리며 뒤로 처지다 가라앉는다
			float i = part - 3.0;
			float r = fract(s * 17.3 + i * 0.37 + COLOR.g * 5.1);
			float r2 = fract(s * 31.7 + i * 0.61 + COLOR.b * 3.3);
			float life = 0.7 + 0.6 * r;
			gone = age > 0.0 && age < life ? age / life : 1.0;
			float slow = 1.0 - exp(-max(age, 0.0) * 4.0);
			vec2 c = go * px * (0.35 - 1.1 * r) * slow + side * px * (0.2 + 0.55 * r2) * slow;
			c.y -= (26.0 + 34.0 * r) * slow - 40.0 * gone * gone - 5.0 * sin(age * 6.0 + r2 * 20.0);
			c.x += 7.0 * sin(age * 4.6 + r * 20.0);
			pos = c + vec2(v, u * 2.0 - 1.0) * (2.6 + 4.4 * r2 * r2) * (1.0 - 0.5 * gone);
		}
		k = vec4(part, s, age, gone);
		q = vec2(v, u);
		VERTEX = gone < 1.0 ? pos : vec2(0.0);
	}
}

float soft(vec2 p) {
	return smoothstep(0.26, 0.74, texture(noise_tex, p).r);
}

void fragment() {
	float v = q.x;
	float u = q.y;
	vec3 o;
	float a;
	if (groove && COLOR.b < 0.5) {  // 갈린 길: 얕은 골에 고인 푸른 그늘, 몸이 쓸고 간 긴 결
		float scrape = soft(vec2(u * 0.0044 + 0.2, v * 0.24 + 0.1));  // 다져진 눈 덩이
		float grit = soft(vec2(u * 0.0125 + 0.6, v * 0.62 + 0.3));
		float wob = soft(vec2(u * 0.0052, 0.17 + step(0.0, v) * 0.5));
		float edge = 0.98 - 0.42 * wob;
		float wall = v * (COLOR.g * 2.0 - 1.0);  // 푸른 그늘은 빛을 등진 벽과 패인 데만 고인다 (고르게 푸르면 물길로 읽힌다)
		float shade = 0.3 + 0.75 * max(wall, 0.0) + (0.65 * (0.5 - scrape) + 0.3 * (0.5 - grit)) * mix(0.42, 1.0, smoothstep(0.25, 0.75, abs(v)));  // 다져진 가운데는 덜 얼룩진다
		shade += 0.42 * smoothstep(0.34, 0.6, abs(v)) * (1.0 - smoothstep(0.62, 0.82, abs(v)));  // 두둑 밑의 그늘 두 줄
		o = mix(core.rgb, body.rgb, smoothstep(0.05, 0.3, shade));
		o = mix(o, deep.rgb, smoothstep(0.34, 0.66, shade));
		o = mix(o, ink.rgb, smoothstep(0.72, 1.05, shade) * 0.6);
		a = (1.0 - smoothstep(edge - 0.3, edge, abs(v) + 0.12 * (grit - 0.5))) * 0.9;
		a *= smoothstep(0.0, 60.0, u) * (1.0 - smoothstep(0.0, 1.0, COLOR.r * 1.45 - 0.45 * scrape));
		// 갓 밀린 눈: 희고 꽉 찬 굵은 획. 결은 길고 성글며, 시작은 붓이 닿은 듯 갈라진다. 가라앉을 때 패인 데부터 눈길이 드러난다.
		float hair = soft(vec2(u * 0.0011 + 0.2, v * 0.55 + 0.1));
		float thin = soft(vec2(u * 0.0023 + 0.6, v * 1.3 + 0.3));
		float thick = 0.6 + 0.6 * (hair - 0.42) + 0.3 * (thin - 0.5);
		vec3 fo = mix(deep.rgb, body.rgb, smoothstep(0.08, 0.28, thick));
		fo = mix(fo, core.rgb, smoothstep(0.26, 0.42, thick));
		fo = mix(fo, hot.rgb, smoothstep(0.46, 0.64, thick));
		float rim = 0.99 - 0.17 * thin * hair - 0.1 * wob;
		fo = mix(fo, ink.rgb, smoothstep(rim - 0.09, rim - 0.02, abs(v)) * 0.4);  // 가는 먹 테
		float fa = (1.0 - smoothstep(rim - 0.05, rim, abs(v))) * smoothstep(0.0, 16.0, u - 46.0 * hair * (0.35 + 0.65 * thin)) * 0.98;
		float on = smoothstep(0.0, 0.3, COLOR.b / 0.49 * 1.3 - 0.95 * (1.0 - 0.6 * scrape - 0.4 * hair));
		o = mix(o, fo, on);
		a = mix(a, fa, on) * COLOR.a;
		if (bare.a > 0.0) {
			float hoof = 1.0 - smoothstep(0.05, 0.2, abs(abs(v) - 0.36 - 0.1 * (wob - 0.5)) + 0.12 * (grit - 0.5));
			hoof *= smoothstep(0.25, 0.5, soft(vec2(u * 0.021 + step(0.0, v) * 0.47, 0.6)) + 0.25);  // 이어졌다 끊겼다 하는 발굽 자국
			float earth = 1.0 - smoothstep(0.58, 0.78, abs(v) + 0.22 * (wob - 0.5) + 0.12 * (grit - 0.5));
			float crumb = smoothstep(0.62, 0.8, scrape * 0.5 + grit * 0.5) * (1.0 - hoof);
			vec3 e = mix(bare.rgb * 1.3, bare.rgb * 0.55, clamp(hoof + 0.35 * (0.5 - scrape), 0.0, 1.0));
			e = mix(e, body.rgb, crumb * 0.85);
			o = mix(o, e, earth);
			a = mix(a, a * mix(0.6, 1.0, max(hoof, crumb)), earth);
		}
	} else if (groove) {  // 옆으로 밀린 둑: 안쪽이 도톰하게 희고 밖으로 길게 풀린다
		float h = soft(vec2(u * 0.0021 - v * 0.05, v * 0.2 + 0.4));
		float fine = soft(vec2(u * 0.0062, v * 0.55 + 0.7));
		float lim = 0.42 + 0.58 * soft(vec2(u * 0.0027 + 0.6, 0.35));
		float ridge = smoothstep(0.0, 0.22, v) * (1.0 - smoothstep(0.22, 0.75, v));
		float on = (1.0 - COLOR.b) / 0.49;  // 갓 밀린 둑은 더 희고 덜 성기다
		float lit = 0.2 + 0.32 * on + 0.8 * ridge + 0.4 * (h - 0.5) + (COLOR.g - 0.5) * 0.35;
		o = mix(deep.rgb, body.rgb, smoothstep(0.1, 0.4, lit));
		o = mix(o, core.rgb, smoothstep(0.38, 0.62, lit));
		o = mix(o, hot.rgb, smoothstep(0.62, 0.85, lit));
		a = smoothstep(0.0, 0.14, v - 0.3 * soft(vec2(u * 0.0058 + 0.1, 0.8))) * (1.0 - smoothstep(lim - 0.4, lim, v * 1.12 + 0.2 * (fine - 0.5))) * mix(0.88, 0.98, on);
		float dry = COLOR.r * 1.35;
		a *= smoothstep(dry - 0.25, dry + 0.06, h * 0.45 + fine * 0.35 + 0.2) * smoothstep(0.05, 0.95, COLOR.a - 0.4 * (h - 0.5));
	} else if (k.x < 2.5) {  // 눈발: 꼬리 쪽으로 풀리는 긴 결
		float strand = soft(vec2(v * 0.15 + k.y * 7.0, u * 0.44 + k.y * 3.0 + k.z * 0.16));
		float grain = soft(vec2(v * 0.44 + k.y * 3.0, u * 1.1 + k.y * 5.0 + k.z * 0.3));
		float lim = 1.0 - 0.55 * strand * (0.35 + 0.9 * u);
		a = 1.0 - smoothstep(lim - 0.5, lim, abs(v));
		float young = 1.0 - smoothstep(0.14, 0.42, k.z);  // 갓 튄 눈은 희고 촘촘하다
		float lit = 0.42 + 0.34 * young + 0.6 * (strand - 0.45) - 0.22 * u - 0.28 * v + 0.18 * (grain - 0.5);
		o = mix(deep.rgb, body.rgb, smoothstep(0.12, 0.36, lit));
		o = mix(o, core.rgb, smoothstep(0.36, 0.56, lit));
		o = mix(o, hot.rgb, smoothstep(0.6, 0.82, lit));
		float dry = k.w * 1.2 + 0.55 * u * (0.3 + k.w);  // 꼬리부터 가루로 흩어진다
		a *= smoothstep(dry - 0.3, dry + 0.02, strand * 0.5 + grain * 0.4 + 0.22 + 0.2 * young);
		a *= mix(0.78, 0.96, young) * smoothstep(0.0, 0.22, u);
	} else {
		a = (1.0 - smoothstep(0.45, 1.0, length(vec2(v, u * 2.0 - 1.0)))) * (1.0 - smoothstep(0.6, 1.0, k.w));
		o = hot.rgb;
	}
	COLOR = vec4(o, a);
}
