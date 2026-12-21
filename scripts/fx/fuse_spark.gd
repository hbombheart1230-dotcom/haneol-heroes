class_name FuseSpark
extends RefCounted
## 도화선 새끼줄 + 불티 그리기 (FuseArt에서 나눔, 12-22): 구멍 hole에서 fuse_path를 남은 몫 frac만큼, 그 끝에 불티 (빛 번짐 → 먹 테 →
## 주황 → 흰 심 → 먹 테 두른 불똥) + 먹 연기 두 뭉치, 불 붙는 순간 번쩍. 마지막 crackle_time초 지지직 (FuseArt.crackle).
## s = 3D 화면 px 1의 그림 px, flip = 몸이 왼쪽을 보면 -1. 그리기 ≈ 5 (연기·빛 번짐, 줄 한 묶음, 심 3, 불똥).


static func draw(ci: CanvasItem, d: FuseBlastData, hole: Vector2, st: Dictionary, s: float, flip: float, clock: float, lit_at: float) -> void:
	var pts := PackedVector2Array()
	for p in FuseArt.cut(d.fuse_path, float(st.frac)):
		pts.append(hole + Vector2(p.x * flip, p.y) * s)
	var tip := pts[pts.size() - 1]
	var heat := FuseArt.crackle(float(st.left), d.crackle_time)  # 마지막 crackle_time초: 0 → 1 (지지직이 빨라지고 불티가 커짐)
	var grow := lerpf(1.0, d.tell_grow, heat)
	var hz := lerpf(d.flick_hz, d.flick_hz_end, heat)
	var flick := 0.8 + 0.2 * sin(clock * hz * TAU * 0.5) + 0.1 * sin(clock * 37.0)
	var tick := floorf(clock * hz)  # 지지직 한 번 = 한 칸 (불똥 자리·튐이 칸마다 바뀜)
	tip += Vector2(FuseArt._hash(tick, 1.0) - 0.5, FuseArt._hash(tick, 2.0) - 0.5) * d.jitter_px * heat * s
	var flare := clampf(1.0 - (clock - lit_at) / maxf(d.flare_time, 0.01), 0.0, 1.0) if lit_at >= 0.0 else 0.0
	# 먹 연기: 불티 위로 두 뭉치가 번갈아 피어오른다 (불 붙는 순간은 큰 한 뭉치).
	for i in 2:
		var ph := fposmod(clock * 0.9 + i * 0.5, 1.0)
		var at := tip + Vector2(sin(ph * 3.0 + i) * 10.0, -ph * 65.0) * s
		InkPaint.wash(ci, at, (10.0 + ph * 22.0) * s, Color(d.smoke_color, d.smoke_color.a * (1.0 - ph)))
	if flare > 0.0:
		InkPaint.wash(ci, tip + Vector2(0, -20) * s, d.glow_px * d.flare_k * s * (1.4 - flare * 0.4), Color(d.smoke_color, d.smoke_color.a * flare * 1.6))
	# 새끼줄: 먹 테 + 삼빛 속 (붓 획, 한 묶음).
	var b := InkBatch.new()
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], (d.rope_width + 5.0) * s, d.ink_color)
	for i in pts.size() - 1:
		b.stroke(pts[i], pts[i + 1], d.rope_width * s, d.rope_color)
	b.flush(ci)
	# 불티: 빛 번짐 → 먹 테 → 주황 → 흰 심 → 먹 테 두른 불똥 (어두운 갑옷·연기·붉은 원 위에서도 살게).
	var g := d.glow_px * s * grow * flick * (1.0 + flare * (d.flare_k - 1.0))
	InkPaint.wash(ci, tip, g, d.glow_color)
	var core := d.core_px * s * grow * flick
	InkPaint.stamp(ci, InkPaint.DOT, tip, 0.0, Vector2.ONE * core * d.rim_k, d.ink_color)
	InkPaint.stamp(ci, InkPaint.DOT, tip, clock * 3.0, Vector2.ONE * core, d.core_color)
	InkPaint.stamp(ci, InkPaint.DOT, tip, -clock * 5.0, Vector2.ONE * core * 0.55, d.hot_color)
	var n := roundi(lerpf(float(d.spark_n), float(d.spark_n_end), heat))
	for pass_i in 2:  # 먼저 먹 테, 그 위에 밝은 불똥
		for i in n:
			var ang := TAU * (float(i) + FuseArt._hash(tick, 3.0 + i)) / float(n) - PI * 0.5
			var ln := d.spark_px * s * grow * (0.5 + 0.5 * FuseArt._hash(tick, 7.0 + i)) * (1.0 + 0.3 * heat)
			if pass_i == 0:
				InkPaint.tail(ci, tip, Vector2.from_angle(ang), ln * 1.1, 16.0 * s, d.ink_color)
			else:
				InkPaint.tail(ci, tip, Vector2.from_angle(ang), ln, 9.0 * s, d.hot_color if i % 2 == 0 else d.core_color)
