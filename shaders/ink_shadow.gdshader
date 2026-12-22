shader_type canvas_item;
// 먹 그림자 (순신 칼바람, YiStormShadow 12-23): 구운 몸 칸의 꼴(알파)만 빌려 짙은 쪽빛 먹으로 다시 칠한다.
// 붓결을 따라 가장자리가 흔들리고 마른 붓처럼 끊기며, 정점 알파(남은 몫 1 → 0)가 줄면 붓결 한 올씩 갉아져 사라진다.
// 그림 색은 쓰지 않는다 (얼굴·옷이 보이면 영웅이 둘로 읽힌다). 값은 YiStormShadowData.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 deep : source_color = vec4(0.045, 0.055, 0.15, 0.94);
uniform vec4 wash : source_color = vec4(0.15, 0.19, 0.42, 1.0);
uniform vec4 rim : source_color = vec4(0.5, 0.57, 0.78, 0.5);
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
	float a = texture(TEXTURE, uv).a;
	vec2 o = TEXTURE_PIXEL_SIZE * edge_px;
	float inner = min(min(texture(TEXTURE, uv + vec2(o.x, 0.0)).a, texture(TEXTURE, uv - vec2(o.x, 0.0)).a),
		min(texture(TEXTURE, uv + vec2(0.0, o.y)).a, texture(TEXTURE, uv - vec2(0.0, o.y)).a));
	float edge = 1.0 - smoothstep(0.1, 0.8, inner);
	vec3 col = mix(deep.rgb, wash.rgb, smoothstep(0.5, 0.78, hair) * 0.7);
	col = mix(col, rim.rgb, edge * rim.a * smoothstep(0.42, 0.62, blot));
	a *= 1.0 - edge * fray * smoothstep(0.42, 0.62, hair);
	float gone = (1.0 - life) * 1.15;
	a *= smoothstep(gone - 0.15, gone, mix(hair, blot, 0.25));
	COLOR = vec4(col, a * deep.a);
}
