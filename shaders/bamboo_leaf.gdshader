shader_type canvas_item;
// 푸른 댓잎 하나 (OutburstFx, 33): 네모 칸 안에 한쪽이 뾰족한 길쭉한 잎을 셈으로 그린다. 앞 = +x.
// INSTANCE_CUSTOM.x = 잎마다 다른 빛과 휨. 그림 파일·화면 읽기 없음 (gl_compatibility).

uniform vec4 ink : source_color = vec4(0.07, 0.17, 0.12, 1.0);
uniform vec4 body : source_color = vec4(0.23, 0.50, 0.33, 1.0);
uniform vec4 light : source_color = vec4(0.66, 0.80, 0.52, 1.0);

varying flat float own;

void vertex() {
	own = INSTANCE_CUSTOM.x;
}

void fragment() {
	float x = UV.x;
	float y = (UV.y - 0.5) * 2.0;
	y -= (own - 0.5) * 0.9 * (x - x * x) * 2.0;  // 잎마다 조금씩 휜다
	float w = 0.62 * pow(x, 0.55) * pow(max(1.0 - x, 0.0), 0.85) * 1.75;  // 밑은 둥글고 끝은 뾰족하다
	float e = w - abs(y);
	float aa = max(fwidth(y), 0.02);
	float shape = smoothstep(0.0, aa * 1.5, e);
	vec3 c = mix(body.rgb, light.rgb, smoothstep(0.1, 0.9, own) * 0.7 + 0.3 * step(0.0, y));  // 결을 따라 한쪽이 밝다
	c = mix(c, light.rgb, (1.0 - smoothstep(0.0, aa * 1.6, abs(y))) * 0.6 * step(x, 0.86));  // 가운데 결
	c = mix(ink.rgb, c, smoothstep(aa * 0.8, aa * 2.6, e));  // 가는 먹 테
	COLOR = vec4(c, shape * COLOR.a);
}
