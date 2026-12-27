shader_type canvas_item;
// 사임당 발묵 붓길이 그어지는 동안 (32, SaInkPathFx): 띠들의 그물은 한 번만 만들고, 붓끝이 어디까지 갔나(grow)만 틀마다 받는다.
// 그림은 간 만큼의 길에 펴진다 (SaBrushBatch.ribbon과 같은 셈): 뾰족한 끝과 마른 결이 붓끝을 따라간다. 다 그은 뒤에는 쓰지 않는다.
// UV.x = 길의 몫, UV.y = 옆 (0~1) + 2 × 띠 번호, COLOR = 띠의 색.
uniform vec4 reach[64];  // 떠나는 몫, 멈추는 몫, fat (0 = 그림을 뒤집지 않음), 어느 grow
uniform vec4 edge[64];   // grow에 곱하는 배율, soak, dry, 1 = soak을 다 그은 길로 셈 (자라는 동안 떠나는 자리가 뚝 짙어지지 않게)
uniform vec2 grow = vec2(0.0);
varying vec4 ink;
varying vec2 at;
varying flat vec4 run;   // 떠나는 몫, 지금 끝, fat, 다 그은 끝
varying flat vec3 wet;

void vertex() {
	int i = clamp(int(UV.y * 0.5 + 0.25), 0, 63);
	at = vec2(UV.x, UV.y - 2.0 * float(i));
	ink = COLOR;
	run = vec4(reach[i].x, min(reach[i].y, grow[int(reach[i].w + 0.5)] * edge[i].x), reach[i].z, min(reach[i].y, edge[i].x));
	wet = edge[i].yzw;
}

void fragment() {
	float far = run.y - run.x;
	float u = (at.x - run.x) / max(far, 0.001);
	if (far < 0.01 || u > 1.0) {
		discard;
	}
	u = max(u, 0.0);
	vec4 c = ink;
	c.a *= (wet.x > 0.0 ? min((wet.z > 0.5 ? (at.x - run.x) / max(run.w - run.x, 0.001) : u) / wet.x, 1.0) : 1.0) * (1.0 - wet.y * clamp((u - 0.6) / 0.4, 0.0, 1.0));
	COLOR = c * texture(TEXTURE, vec2(run.z > 0.0 ? pow(1.0 - u, run.z) : u, at.y));
}
