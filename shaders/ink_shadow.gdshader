shader_type canvas_item;
// 먹 그림자 (순신 칼바람, YiStormShadow 12-23): 구운 몸 칸의 꼴(알파)만 빌려 짙은 쪽빛 먹으로 다시 칠한다.
// 붓결을 따라 가장자리가 흔들리고 마른 붓처럼 끊기며, 정점 알파(남은 몫 1 → 0)가 줄면 붓결 한 올씩 갉아져 사라진다.
// 그림 색은 버리고 농담만 조금 빌린다: 두정갑·전립은 먹 농담으로, 쇠(칼날)는 옅은 줄로 — 색이 보이면 영웅이 둘로, 농담이 없으면 덩어리로 읽힌다. 값은 YiStormShadowData.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 deep : source_color = vec4(0.045, 0.055, 0.15, 0.94);
uniform vec4 wash : source_color = vec4(0.15, 0.19, 0.42, 1.0);
uniform vec4 rim : source_color = vec4(0.74, 0.81, 0.95, 0.9);
uniform float rim_px = 3.0;
// 옷 농담이 비치는 몫, 칼날 옅은 줄 세기.
uniform float detail = 0.9;
uniform float blade = 0.6;
uniform float edge_px = 4.0;
uniform float fray = 0.65;
uniform vec2 stroke = vec2(0.88, -0.47);

varying float life;
varying vec2 px;

void vertex() {
	life = COLOR.a;
	px = VERTEX;
}

void fragment() {
	vec2 along = normalize(stroke);
	vec2 q = vec2(dot(px, along), dot(px, vec2(-along.y, along.x)));
	float hair = texture(noise_tex, q * vec2(0.0022, 0.021)).r;  // 긴 붓결
	float blot = texture(noise_tex, px * 0.0065).r;  // 번짐
	vec2 uv = UV + (vec2(hair, blot) - 0.5) * 2.0 * edge_px * TEXTURE_PIXEL_SIZE;
	vec4 src = texture(TEXTURE, uv);
	float a = src.a;
	float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	float sat = max(src.r, max(src.g, src.b)) - min(src.r, min(src.g, src.b));
	float steel = smoothstep(0.42, 0.66, lum) * (1.0 - smoothstep(0.12, 0.3, sat));  // 무채색으로 밝은 곳 = 칼날
	vec2 o = TEXTURE_PIXEL_SIZE * edge_px;
	float inner = min(min(texture(TEXTURE, uv + vec2(o.x, 0.0)).a, texture(TEXTURE, uv - vec2(o.x, 0.0)).a),
		min(texture(TEXTURE, uv + vec2(0.0, o.y)).a, texture(TEXTURE, uv - vec2(0.0, o.y)).a));
	float edge = 1.0 - smoothstep(0.1, 0.8, inner);
	vec3 col = mix(deep.rgb, wash.rgb, clamp(smoothstep(0.48, 0.74, hair) * 0.4 + smoothstep(0.16, 0.6, lum) * detail, 0.0, 1.0));
	col = mix(col, rim.rgb, steel * blade);
	a *= 1.0 - edge * fray * (1.0 - steel) * smoothstep(0.42, 0.62, hair);
	// 몸 바깥 붓 테: 끊긴 한 획 (안쪽 먹을 가리지 않아 무리 속에서도 베는 꼴이 남는다)
	vec2 r = TEXTURE_PIXEL_SIZE * rim_px * (0.6 + 0.9 * blot);
	float near = max(max(texture(TEXTURE, uv + vec2(r.x, 0.0)).a, texture(TEXTURE, uv - vec2(r.x, 0.0)).a),
		max(texture(TEXTURE, uv + vec2(0.0, r.y)).a, texture(TEXTURE, uv - vec2(0.0, r.y)).a));
	near = max(near, max(texture(TEXTURE, uv + r * 0.7).a, texture(TEXTURE, uv - r * 0.7).a));
	float line = smoothstep(0.3, 0.7, near) * (1.0 - a) * rim.a * smoothstep(0.38, 0.54, blot);
	float ink = a * deep.a;
	float all = max(ink + line * (1.0 - ink), 0.0001);
	col = (col * ink + rim.rgb * line * (1.0 - ink)) / all;
	float gone = (1.0 - life) * 1.15;
	COLOR = vec4(col, all * smoothstep(gone - 0.15, gone, mix(hair, blot, 0.25)));
}
