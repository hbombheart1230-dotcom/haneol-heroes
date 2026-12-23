shader_type canvas_item;
// 날아가는 벌 하나 (BeeStream, 12-23 '그림이 아닌 그래픽'): 네모 칸 안에 줄무늬 배·머리·떨리는 날개를 셈으로 그린다. 앞 = +x.
// INSTANCE_CUSTOM.x = 날개 때 어긋남. 그림 파일·화면 읽기 없음 (gl_compatibility).

uniform vec4 ink : source_color = vec4(0.17, 0.10, 0.02, 1.0);
uniform vec4 amber : source_color = vec4(0.93, 0.66, 0.16, 1.0);
uniform vec4 wing : source_color = vec4(1.0, 0.96, 0.78, 0.8);

varying flat float beat;

void vertex() {
	beat = INSTANCE_CUSTOM.x;
}

float oval(vec2 p, vec2 at, vec2 r, float turn) {
	vec2 d = p - at;
	float c = cos(turn);
	float s = sin(turn);
	d = vec2(c * d.x + s * d.y, c * d.y - s * d.x) / r;
	return 1.0 - smoothstep(0.82, 1.0, length(d));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float flap = sin(TIME * 95.0 + beat * 6.28);
	float up = oval(p, vec2(-0.12, -0.42), vec2(0.2, 0.5), -0.35 + 0.45 * flap);
	float down = oval(p, vec2(-0.12, 0.42), vec2(0.2, 0.5), 0.35 - 0.45 * flap);
	vec4 c = vec4(wing.rgb, wing.a * max(up, down));
	float rim = oval(p, vec2(-0.1, 0.0), vec2(0.72, 0.33), 0.0);
	float belly = oval(p, vec2(-0.12, 0.0), vec2(0.62, 0.25), 0.0);
	float head = oval(p, vec2(0.58, 0.0), vec2(0.24, 0.23), 0.0);
	float band = smoothstep(-0.15, 0.25, sin(p.x * 15.0 + 0.9));
	c = mix(c, vec4(ink.rgb, 1.0), max(rim, head));
	c = mix(c, vec4(amber.rgb * (1.12 - 0.5 * (p.y + 0.25)), 1.0), belly * band);
	COLOR = vec4(c.rgb, c.a * COLOR.a);
}
