class_name FxBeatPlay
extends RefCounted
## FxBeatSeq를 터뜨린다: 박자마다 시각·자리를 정해 Feedback.vfx_burst를 타이머로 부른다.
## plan은 순수 계산 (시험용). Feedback이 없으면 play는 아무 일도 안 함 → 시험 안전.
## path: 0~1 → 세계 자리 (용 머리 길·물줄기 등, 기술이 준다). 비면 PATH 박자는 가운데에 놓인다.


## [{vfx, pos, dir, fit, delay, phase, beat}] (시각 순). beat.is_over()면 vfx 대신 몸 위 붓 그림.
static func plan(seq: FxBeatSeq, stage: int, pos: Vector2, dir: Vector2, r: float,
		path: Callable = Callable()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if seq == null or not seq.enabled:
		return out
	var fwd := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var side := fwd.orthogonal()
	for b in seq.beats:
		if b == null or (b.vfx == null and not b.is_over()) or not b.on_at(stage):
			continue
		var n := b.count_at(stage)
		for i in n:
			var f := 0.5 if n <= 1 else float(i) / float(n - 1)
			var p := lerpf(b.span.x, b.span.y, f)
			var at := pos
			var along := fwd
			if b.place == FxBeat.Place.PATH and path.is_valid():
				at = path.call(p)
				var ahead: Vector2 = path.call(minf(p + 0.02, 1.0)) - path.call(maxf(p - 0.02, 0.0))
				if ahead.length_squared() > 0.0001:
					along = ahead.normalized()
			var jig := b.scatter * (1.0 if i % 2 == 0 else -1.0) * (0.5 + 0.5 * f)
			at += (fwd * b.offset.x + side * (b.offset.y + jig)) * r
			var d := fwd
			match b.dir_mode:
				FxBeat.Dir.OUT:
					d = (at - pos).normalized() if (at - pos).length_squared() > 0.0001 else fwd
				FxBeat.Dir.ALONG:
					d = along
			out.append({"vfx": b.vfx, "pos": at, "dir": d, "fit": r * b.size_k,
				"delay": maxf(b.at + b.every * i + (b.path_time * p if b.place == FxBeat.Place.PATH else 0.0), 0.0), "phase": b.phase, "beat": b})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["delay"]) < float(y["delay"]))
	return out


## 시차는 게임 시간 (VfxStack과 같음: 멈춤·느린 시간에 같이 느려짐). 그리기는 VfxStack.one (그림·바닥 자국·입자).
static func play(seq: FxBeatSeq, level: int, pos: Vector2, dir: Vector2, r: float, path: Callable = Callable()) -> void:
	var fb := Feedback.instance
	if fb == null or fb.decals == null or not fb.decals.is_inside_tree():
		return
	var ref: WeakRef = weakref(fb.decals)
	for it in plan(seq, GrowthStep.stage(level), pos, dir, r, path):
		var b: FxBeat = it["beat"]
		if b.is_over():
			_over_later(b, it, fb)
			continue
		var v: SkillVfxData = it["vfx"]
		var at: Vector2 = it["pos"]
		var to: Vector2 = it["dir"]
		var fit: float = it["fit"]
		if float(it["delay"]) <= 0.0:
			VfxStack.one(v, fb.decals, at, to, fit)
			continue
		fb.decals.get_tree().create_timer(float(it["delay"]), false, true).timeout.connect(func() -> void:
			var d := ref.get_ref() as VfxDecals
			if d and d.is_inside_tree():
				VfxStack.one(v, d, at, to, fit))


## 몸 위 붓 그림 (FxLayer, 적 몸 위): 늦게 터지는 것도 게임 시간.
static func _over_later(b: FxBeat, it: Dictionary, fb: Feedback) -> void:
	if fb.fx == null or not fb.fx.is_inside_tree():
		return
	var at: Vector2 = it["pos"]
	var to: Vector2 = it["dir"]
	var length := float(it["fit"]) * 2.0 * b.over_len
	var draw := func(layer: FxLayer) -> void:
		layer.add_brush(b.over_tex, at, to, length, length * b.over_width, b.over_time, b.over_color, b.over_rim)
	if float(it["delay"]) <= 0.0:
		draw.call(fb.fx)
		return
	var ref: WeakRef = weakref(fb.fx)
	fb.fx.get_tree().create_timer(float(it["delay"]), false, true).timeout.connect(func() -> void:
		var l := ref.get_ref() as FxLayer
		if l and l.is_inside_tree():
			draw.call(l))
