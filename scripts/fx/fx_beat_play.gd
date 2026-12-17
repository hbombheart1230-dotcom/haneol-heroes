class_name FxBeatPlay
extends RefCounted
## FxBeatSeq를 터뜨린다: 박자마다 시각·자리를 정해 Feedback.vfx_burst를 타이머로 부른다.
## plan은 순수 계산 (시험용). Feedback이 없으면 play는 아무 일도 안 함 → 시험 안전.
## path: 0~1 → 세계 자리 (용 머리 길·물줄기 등, 기술이 준다). 비면 PATH 박자는 가운데에 놓인다.


## [{vfx, pos, dir, fit, delay, phase, beat}] (시각 순). beat.is_over()면 vfx 대신 몸 위 붓 그림.
## hits: [{pos: Vector2, t: float, node?: Node2D}] 맞은 적 자리와 맞는 시각 (TARGETS 박자만 씀). node가 있으면 터질 때 그 적의 그때 자리 (끌려오는 적).
static func plan(seq: FxBeatSeq, stage: int, pos: Vector2, dir: Vector2, r: float,
		path: Callable = Callable(), hits: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	seq = seq.live() if seq else null
	if seq == null or not seq.enabled:
		return out
	var fwd := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var side := fwd.orthogonal()
	for b in seq.beats:
		if b == null or (b.vfx == null and b.flip == null and not b.is_over()) or not b.on_at(stage):
			continue
		if b.skip_if_flipbook and FlipbookSwitch.is_on():
			continue
		if b.place == FxBeat.Place.TARGETS:
			_targets(out, b, stage, pos, fwd, r, hits)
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
				"delay": maxf(b.at + b.gap_at(i) + (b.path_time * p if b.place == FxBeat.Place.PATH else 0.0), 0.0), "phase": b.phase, "beat": b})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["delay"]) < float(y["delay"]))
	return out


## 맞은 적마다 하나 (가까운 적부터 상한까지). 방향 = 가운데 → 적 (몸 위 호가 바깥을 향함).
static func _targets(out: Array[Dictionary], b: FxBeat, stage: int, pos: Vector2, fwd: Vector2, r: float, hits: Array) -> void:
	var cap := b.count_at(stage) if not b.count_by_stage.is_empty() else 6
	var list := hits.duplicate()
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return pos.distance_squared_to(x["pos"]) < pos.distance_squared_to(y["pos"]))
	for i in mini(cap, list.size()):
		var at: Vector2 = list[i]["pos"]
		var d := (at - pos).normalized() if (at - pos).length_squared() > 0.0001 else fwd
		out.append({"vfx": b.vfx, "pos": at + d * b.offset.x * r, "dir": d, "fit": r * b.size_k,
			"delay": maxf(b.at + float(list[i].get("t", 0.0)), 0.0), "phase": b.phase, "beat": b,
			"node": list[i].get("node"), "off": d * b.offset.x * r})


## 시차는 게임 시간 (VfxStack과 같음: 멈춤·느린 시간에 같이 느려짐). 그리기는 VfxStack.one (그림·바닥 자국·입자).
static func play(seq: FxBeatSeq, level: int, pos: Vector2, dir: Vector2, r: float, path: Callable = Callable(),
		hits: Array = []) -> void:
	var fb := Feedback.instance
	if fb == null or fb.decals == null or not fb.decals.is_inside_tree():
		return
	for c in (seq.flips if seq else []):  # 여러 장 효과 (스위치·단계는 FlipbookFx.cue가 본다)
		FlipbookFx.cue(c, GrowthStep.stage(level), pos, dir, r)
	var ref: WeakRef = weakref(fb.decals)
	for it in plan(seq, GrowthStep.stage(level), pos, dir, r, path, hits):
		var b: FxBeat = it["beat"]
		if b.flip:  # 여러 장 그림 (박자 자리·시각에)
			_flip_later(b.flip, GrowthStep.stage(level), it, r, fb)
			if b.vfx == null:
				continue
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


## 여러 장 그림을 박자 자리·시각에 (게임 시간).
static func _flip_later(c: FlipbookCue, stage: int, it: Dictionary, r: float, fb: Feedback) -> void:
	var at: Vector2 = it["pos"]
	var to: Vector2 = it["dir"]
	if float(it["delay"]) <= 0.0:
		FlipbookFx.cue(c, stage, at, to, r)
		return
	fb.decals.get_tree().create_timer(float(it["delay"]), false, true).timeout.connect(func() -> void:
		FlipbookFx.cue(c, stage, at, to, r))


## 몸 위 붓 그림 (FxLayer, 적 몸 위): 늦게 터지는 것도 게임 시간.
static func _over_later(b: FxBeat, it: Dictionary, fb: Feedback) -> void:
	if fb.fx == null or not fb.fx.is_inside_tree():
		return
	var at: Vector2 = it["pos"]
	var to: Vector2 = it["dir"]
	var length := b.over_px if b.over_px > 0.0 else float(it["fit"]) * 2.0 * b.over_len
	var draw := func(layer: FxLayer) -> void:
		layer.add_brush(b.over_tex, at, to, length, length * b.over_width, b.over_time, b.over_color, b.over_rim)
	if float(it["delay"]) <= 0.0:
		draw.call(fb.fx)
		return
	var ref: WeakRef = weakref(fb.fx)
	var who: WeakRef = weakref(it["node"]) if it.get("node") is Node2D else null
	var off: Vector2 = it.get("off", Vector2.ZERO)
	fb.fx.get_tree().create_timer(float(it["delay"]), false, true).timeout.connect(func() -> void:
		var l := ref.get_ref() as FxLayer
		if l == null or not l.is_inside_tree():
			return
		var en := who.get_ref() as Node2D if who else null
		if en and en.is_inside_tree():  # 끌려온 적: 그때 몸 위
			l.add_brush(b.over_tex, en.global_position + off, to, length, length * b.over_width, b.over_time, b.over_color, b.over_rim)
		else:
			draw.call(l))


## 적 목록 → hits (모두 같은 시각 t). 기술이 맞히는 적을 넘길 때.
static func hits_of(enemies: Array, t: float = 0.0, delays: PackedFloat32Array = PackedFloat32Array()) -> Array:
	var out := []
	for i in enemies.size():
		var en := MetaRef.valid(enemies[i]) as Node2D  # 이미 풀린 적은 캐스트 전에 걸러 낸다 (test_freed_cast)
		if en:
			out.append({"pos": en.global_position, "t": delays[i] if i < delays.size() else t, "node": en})
	return out
