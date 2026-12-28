shader_type canvas_item;
// 갈라 서는 눈벽 (SnowWall, 33 모용희 필살): 조각 하나 = 눈마루 하나. 일어섬·말림·흩어짐을 남은 시간(due)으로 셈한다. 그림 파일 없음.
// 꼭짓점 x = 가로 -1..1 + 4 × 부분 (0 바람 획 · 1 눈마루 · 2 흩는 가루), y = 길이 0..1.
// INSTANCE_CUSTOM = (늦음, 키 px, 말리는 쪽, 씨) · COLOR = (밀려오는 px ÷ 100, 바람 쪽 바퀴, 바람 길이 ÷ 400, 가루 몫).

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 hot : source_color = vec4(1.0);
uniform vec4 core : source_color = vec4(0.97, 0.985, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.86, 0.92, 0.965, 1.0);
uniform vec4 deep : source_color = vec4(0.60, 0.74, 0.85, 1.0);
uniform vec4 ink : source_color = vec4(0.46, 0.60, 0.72, 1.0);
uniform bool air = false;
uniform vec2 due = vec2(-99.0);
uniform vec2 stay = vec2(0.3, 0.32);
uniform float fade = 0.4;
uniform float rise = 0.16;
uniform float wind = 0.7;

varying flat vec4 k;  // 부분, 씨, 닿은 뒤 초, 삭은 몫
varying vec2 q;
varying flat vec2 m2;  // 말리는 쪽, 일어선 몫

void vertex() {
	float part = floor((VERTEX.x + 2.0) / 4.0);
	float v = VERTEX.x - part * 4.0;
	float u = VERTEX.y;
	float left = due.y + INSTANCE_CUSTOM.x;
	float px = INSTANCE_CUSTOM.y;
	float s = INSTANCE_CUSTOM.w;
	float curl = INSTANCE_CUSTOM.z;
	float age = -left;
	float gone = clamp((age - stay.y) / fade, 0.0, 1.0);
	float up = 1.0 - smoothstep(0.0, rise, left);
	vec2 pos = vec2(0.0);
	bool show = false;
	if (part < 0.5) {  // 바람: 길을 따라 휙 지나간다
		float len = COLOR.b * 400.0;
		float beat = left * 2.6 + s * 3.0;
		float run = 1.0 - fract(beat);
		show = !air && len > 1.0 && left < wind && left > 0.0;
		float ang = COLOR.g * 6.28318;
		vec2 g = vec2(cos(ang), sin(ang));
		vec2 n = vec2(-g.y, g.x);
		pos = g * len * (run * 1.0 - 0.4 + 0.45 * (u - 0.5)) + n * (sin(u * 3.6 + run * 4.0 + s * 6.0) * 9.0 + v * 8.0);
		gone = 1.0 - sin(run * 3.14159) * smoothstep(0.0, 0.25, wind - left);
	} else if (part < 1.5) {
		show = !air && left < rise && gone < 1.0;
		float h = px * (0.62 + 0.2 * up + 0.18 * (1.0 - exp(-max(age, 0.0) * 14.0))) * (1.0 - 0.35 * gone * gone);
		float phi = (1.45 + 0.5 * s) * mix(0.35, 1.0, up) + 0.45 * clamp(age * 2.2, 0.0, 1.0);  // 서면서 말리고, 선 뒤에도 넘어간다
		float p = u * phi;
		vec2 at = vec2(curl * h * 0.62 * (1.0 - cos(p)), -h * 0.86 * sin(min(p, 3.1)) * mix(0.25, 1.0, up));
		vec2 t = normalize(vec2(curl * 0.62 * sin(p), -0.86 * cos(p)) + vec2(0.0001));
		vec2 n = vec2(-t.y, t.x) * curl;
		float w = h * 0.42 * (1.0 - 0.70 * u + 0.35 * pow(1.0 - u, 6.0)) * mix(0.6, 1.0, up);
		float come = left > 0.0 ? -left / rise : 0.7 * (1.0 - exp(-age * 6.0));  // 바람 위쪽에서 밀려와 제자리를 지난다
		pos = at + n * v * w + vec2(curl * COLOR.r * 100.0 * come, 0.0);
	} else {
		float life = 0.5;
		float a = age - 0.03;
		show = a > 0.0 && a < life && COLOR.a > 0.05 && (COLOR.a > 0.9) == air;
		gone = a / life;
		float h = px * (0.5 + 0.8 * sqrt(gone));
		vec2 d = normalize(vec2(curl * 1.1, -0.75 + 0.5 * gone));
		vec2 n = vec2(-d.y, d.x);
		pos = vec2(curl * px * 0.35, -px * 0.7) + d * h * u + n * v * h * 0.34;
	}
	k = vec4(part, s, age, gone);
	q = vec2(v, u);
	m2 = vec2(curl, up);
	VERTEX = show ? pos : vec2(0.0);
}

float hair(vec2 p) {
	return clamp((texture(noise_tex, p).r - 0.36) / 0.28, 0.0, 1.0);
}

void fragment() {
	float u = q.y;
	float v = q.x;
	float side = abs(v);
	float s = k.y;
	float gone = k.w;
	vec3 o = body.rgb;
	float a;
	if (k.x < 0.5) {
		float dry = hair(vec2(v * 0.25 + s * 5.1, u * 0.10 + s * 2.0));
		float lim = sin(u * 3.14159);
		a = (1.0 - smoothstep(lim * 0.4, lim, side)) * smoothstep(0.25, 0.55, dry) * (1.0 - gone) * 0.75;
		o = mix(body.rgb, hot.rgb, dry);
	} else if (k.x < 1.5) {
		float strand = hair(vec2(v * 0.26 + s * 7.7, u * 0.24 + s * 3.3));   // 말리는 길을 따라 뭉친 눈결
		float fine = hair(vec2(v * 0.60 + s * 4.9, u * 0.62 - s * 1.7));
		float grain = strand * 0.6 + fine * 0.4;
		float back = v;  // -1 안쪽(그늘) · 1 바깥 등(빛)
		float lim = 1.0 - (0.18 + 0.42 * u) * strand;
		a = 1.0 - smoothstep(lim - 0.10, lim, side);
		a *= smoothstep(1.25 * u - 0.72, 1.25 * u - 0.50, grain);            // 끝은 갈라져 튄다
		a *= smoothstep(0.03, 0.24, u - 0.12 * v * v + 0.22 * (grain - 0.4));  // 뿌리는 둥글게 눈밭에 번진다
		a *= smoothstep(gone * 1.25 - 0.22, gone * 1.25, grain * 0.7 + 0.42 - 0.32 * u);
		float lit = smoothstep(-0.55, 0.55, back + 0.5 * (grain - 0.5));
		o = mix(deep.rgb * 0.82, body.rgb, lit);
		o = mix(o, hot.rgb, smoothstep(0.35, 0.8, back + 0.45 * (grain - 0.5)));
		o = mix(o, ink.rgb * 0.62, (1.0 - smoothstep(0.0, 0.28, lim - side)) * (back < 0.0 ? 0.85 : 0.18));
		o = mix(o, hot.rgb, 0.75 * exp(-max(k.z, 0.0) * 12.0) * step(0.0, k.z));
	} else {
		float puff = hair(vec2(v * 0.30 + s * 3.7, u * 0.24 - k.z * 0.18 + s));
		float lim = sin(clamp(u, 0.0, 1.0) * 3.14159) * (0.45 + 0.55 * puff);
		a = (1.0 - smoothstep(lim - 0.35, lim, side)) * smoothstep(gone * 1.1 - 0.15, gone * 1.1 + 0.1, puff) * 0.8;
		o = mix(deep.rgb, hot.rgb, 0.45 + 0.55 * puff);
	}
	COLOR = vec4(o, a);
}
