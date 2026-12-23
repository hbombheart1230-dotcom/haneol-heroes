class_name KillFx
extends Node2D
## 처치·타격 이펙트: 날아가는 시체, 땅에 남는 먹 자국, 먹물 방울, 군대별 죽음 모양 (연기·조각난 종이).
## 한 노드의 _draw로 모두 그린다 (노드를 만들지 않아 모바일에서 가볍다). 개수 상한은 CombatFeelData.

var feel: CombatFeelData
var _b: InkBurstData
## 종이 조각 그리기용 꼭짓점 버퍼 (매 프레임 새 배열을 만들지 않게).
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
const PAPER_SHAPE := [Vector2(-1.0, -0.6), Vector2(0.8, -0.8), Vector2(1.0, 0.5), Vector2(-0.6, 0.7)]
## {flight, tex, scale, offset, tint, t, style, finisher}
var _corpses: Array[Dictionary] = []
## {pos, vel, t, life, r, color}
var _drops: Array[Dictionary] = []
## 연기 덩이·종이 조각·먹 자국: {kind, pos, vel, t, life, r, seed, rot, spin, color}
var _bits: Array[Dictionary] = []


func _init(p_feel: CombatFeelData = null) -> void:
	feel = p_feel if p_feel else CombatFeelData.new()
	_b = feel.burst_data()


func corpse_count() -> int:
	return _corpses.size()


func drop_count() -> int:
	return _drops.size()


func bit_count() -> int:
	return _bits.size()


## 시체 날리기. tex가 없으면(코드 그림 적) 바로 죽음 모양만 터뜨린다.
func launch(pos: Vector2, dir: Vector2, last_damage: int, tex: Texture2D, sprite_scale: float,
		sprite_offset: Vector2, tint: Color, style: StringName, launch_scale: float = 1.0, finisher: bool = false) -> void:
	if tex == null:
		death_burst(pos, style, finisher)
		return
	var flight := CorpseFlight.new(pos, dir, feel.launch_distance(last_damage, launch_scale), feel.launch_height,
		feel.launch_time, feel.launch_spins)
	_corpses.append({"flight": flight, "tex": tex, "scale": sprite_scale, "offset": sprite_offset, "tint": tint,
		"t": 0.0, "style": style, "finisher": finisher})
	while _corpses.size() > maxi(feel.max_corpses, 1):
		var old: Dictionary = _corpses.pop_front()
		var f: CorpseFlight = old["flight"]
		death_burst(f.ground(old["t"]), old["style"], false)


## 먹물 방울: dir 쪽으로 부채꼴로 튄다.
## size·speed = 방울 굵기·빠르기 배율, spread = 퍼지는 각(rad, 0 미만이면 자료 값) — 대장 단계 손맛 (BossHitTier: 휘청은 굵은 먹이 뒤로 뿜음).
func drops(pos: Vector2, dir: Vector2, n: int, color: Color = Ink.INK, size: float = 1.0, speed: float = 1.0, spread: float = -1.0) -> void:
	var base := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.UP
	var sp := _b.drop_spread if spread < 0.0 else spread
	for i in n:
		var v := base.rotated(VfxRng.range_f(-sp, sp)) * _rand(_b.drop_speed) * speed
		_drops.append({"pos": pos + Vector2(0, -_b.drop_lift), "vel": v, "t": 0.0, "life": _rand(_b.drop_life),
			"r": _rand(_b.drop_radius) * size, "color": color, "seed": VfxRng.f() * 10.0})
	while _drops.size() > maxi(feel.max_drops, 0):
		_drops.pop_front()


## 군대별 죽음 모양 + 먹 자국.
func death_burst(pos: Vector2, style: StringName, finisher: bool = false) -> void:
	var mul := maxi(_b.finisher_scale, 1) if finisher else 1
	_bits.append({"kind": "mark", "pos": pos, "t": 0.0, "life": feel.mark_time,
		"r": _b.mark_radius_finisher if finisher else _b.mark_radius, "seed": VfxRng.f() * 10.0})
	var n := feel.kill_drops * mul
	if style == &"paper":
		drops(pos, Vector2.UP, n / 2)
		for i in _b.paper_count * mul:
			_bits.append({"kind": "paper", "pos": pos + _jitter(), "t": 0.0,
				"vel": Vector2(VfxRng.range_f(-_b.paper_speed_x, _b.paper_speed_x), _rand(_b.paper_speed_y)),
				"life": _rand(_b.paper_life), "r": _rand(_b.paper_size), "rot": VfxRng.f() * TAU,
				"spin": VfxRng.range_f(-_b.paper_spin, _b.paper_spin)})
	elif style != &"none":  # none = 속성 모습(DeathFx)이 대신함
		drops(pos, Vector2.UP, n / 2, _b.smoke_color.darkened(0.4))
		for i in _b.smoke_count * mul:
			_bits.append({"kind": "smoke", "pos": pos + _jitter(), "t": 0.0,
				"vel": Vector2(VfxRng.range_f(-_b.smoke_drift_x, _b.smoke_drift_x), _rand(_b.smoke_rise)),
				"life": _rand(_b.smoke_life), "r": _rand(_b.smoke_size), "seed": VfxRng.f() * 10.0})
	if finisher:
		_bits.append({"kind": "ring", "pos": pos, "t": 0.0, "life": _b.ring_time, "r": _b.ring_radius})
	while _bits.size() > maxi(feel.max_kill_bits, 1):  # 가장 오래된 조각부터 제자리에서 지운다
		_bits.pop_front()


func _jitter() -> Vector2:
	return Vector2(VfxRng.range_f(-_b.spawn_jitter.x, _b.spawn_jitter.x), -VfxRng.f() * _b.spawn_jitter.y)


func _rand(range_v: Vector2) -> float:
	return VfxRng.range_f(range_v.x, range_v.y)


func _process(delta: float) -> void:
	# 그릴 것이 없으면 다시 그리지 않는다 (비운 뒤 한 번만 지움, FxLayer와 같이) — 2026-12-03 한가한 틀 측정
	var was := _shown
	step(delta)
	_shown = record_count() > 0
	# 바닥 먹 자국만 남았으면(제자리에서 옅어지기만) 초당 20번, 수가 바뀌면 바로 (RedrawPace)
	if (_shown and not _only_marks()) or (was and not _shown) or (_shown and _pace.due(delta, record_count())):
		queue_redraw()


var _shown := false
var _pace := RedrawPace.new()


## 시체·방울 없이 바닥 자국만 남았나.
func _only_marks() -> bool:
	if not _corpses.is_empty() or not _drops.is_empty():
		return false
	for b in _bits:
		if b["kind"] != "mark":
			return false
	return true


## 지금 있는 시체·방울·조각 수 (FrameLog).
func record_count() -> int:
	return _corpses.size() + _drops.size() + _bits.size()


## 시간 진행 (테스트에서 직접 부른다). 배열을 새로 만들지 않고 제자리에서 지운다 (모바일 GC 부담 줄이기).
func step(delta: float) -> void:
	var i := _corpses.size() - 1
	while i >= 0:
		var c := _corpses[i]
		c["t"] = float(c["t"]) + delta
		var f: CorpseFlight = c["flight"]
		if f.landed(c["t"]):
			_corpses.remove_at(i)
			death_burst(f.to, c["style"], c["finisher"])
		i -= 1
	i = _drops.size() - 1
	while i >= 0:
		var d := _drops[i]
		d["t"] = float(d["t"]) + delta
		if float(d["t"]) >= float(d["life"]):
			_drops.remove_at(i)
		else:
			d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
			d["vel"] = (d["vel"] as Vector2) * maxf(1.0 - _b.drop_damping * delta, 0.0)
		i -= 1
	i = _bits.size() - 1
	while i >= 0:
		var b := _bits[i]
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) >= float(b["life"]):
			_bits.remove_at(i)
		elif b.has("vel"):
			b["pos"] = (b["pos"] as Vector2) + (b["vel"] as Vector2) * delta
			if b["kind"] == "paper":  # 종이는 떨어진다
				b["vel"] = (b["vel"] as Vector2) + Vector2(0, _b.paper_gravity) * delta
				b["rot"] = float(b["rot"]) + float(b["spin"]) * delta
		i -= 1


## 단색 도형(먹 자국·그림자·방울·연기·종이)을 모아 한 번에 (InkBatch). 그림(시체)·선(고리) 앞에서 비워 층 차례 그대로.
var _ib := InkBatch.new()
## 시체 그림 묶음: 바탕 그림(AtlasTexture면 그 atlas) → InkBatch.
var _corpse_batches: Dictionary = {}


## draw_set_transform(center, angle, scale) + draw_texture(tex, -크기/2)와 같은 네 점을 바탕 그림의 묶음에.
func _corpse_quad(tex: Texture2D, center: Vector2, angle: float, scale: float, col: Color) -> void:
	var base := tex
	var src := Rect2(Vector2.ZERO, tex.get_size())
	var at := -tex.get_size() * 0.5
	var size := tex.get_size()
	var atlas := tex as AtlasTexture
	if atlas and atlas.atlas:
		base = atlas.atlas
		src = atlas.region
		at += atlas.margin.position
		size = atlas.region.size
	var full := base.get_size()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		pts.append(center + ((at + corner * size) * scale).rotated(angle))
		uvs.append((src.position + corner * src.size) / full)
	var b: InkBatch = _corpse_batches.get(base)
	if b == null:
		b = InkBatch.new()
		_corpse_batches[base] = b
	b.tex_quad(pts, PackedColorArray([col, col, col, col]), uvs)


## 먹 자국·방울은 붓 그림 한 장(네 점)씩: 점 백여 개짜리 모양을 매 틀 GDScript로 만들던 것 (S20 몰릴 때 2.5ms, 2026-12-03).
const MARK_K := 1.15  ## 튐 그림 반 폭 = 자국 반지름 × 이 값 (예전 덩어리 + 방울 여섯이 닿던 크기)
const DOT_K := 1.12  ## 먹 방울 그림은 판의 약 89%를 채운다
var _marks := InkBatch.new()
var _dots := InkBatch.new()


static func _stamp(into: InkBatch, at: Vector2, half: float, turn: float, color: Color) -> void:
	if half > 0.0:
		into.stamp(Transform2D(turn, at), Rect2(-half, -half, half * 2.0, half * 2.0), color)


func _draw() -> void:
	for b in _bits:
		if b["kind"] == "mark":
			var k := float(b["t"]) / float(b["life"])
			_stamp(_marks, b["pos"], float(b["r"]) * MARK_K, float(b["seed"]), Color(Ink.INK, _b.mark_alpha * (1.0 - k)))
	_marks.flush(self, InkPaint.SPLAT)  # 자국이 맨 밑
	for c in _corpses:  # 그림자(켰으면)를 먼저 모두, 그림은 그림 한 장마다 한 번에 (시체마다 두 번 그리던 것)
		var f: CorpseFlight = c["flight"]
		var t := float(c["t"])
		var g := f.ground(t)
		if _b.corpse_shadow > 0.0:  # 기본 0: 코드로 그린 납작 점은 전투 화면 기본 도형 금지 (2026-12-03)
			_ib.blob(g, _b.corpse_shadow * (1.0 - f.lift(t) / maxf(f.height * 2.0, 1.0)), Color(Ink.INK, 0.18), 1.3, 0.08, 0.4)
		var col: Color = c["tint"]
		col.a = 1.0 - _b.corpse_fade * f.progress(t)
		_corpse_quad(c["tex"], g + (c["offset"] as Vector2) * float(c["scale"]) + Vector2(0, -f.lift(t)), f.angle(t), float(c["scale"]), col)
	if not _corpses.is_empty():
		_ib.flush(self)  # 그림자가 시체 밑에
		for tex: Texture2D in _corpse_batches:
			(_corpse_batches[tex] as InkBatch).flush(self, tex)
		_corpse_batches.clear()  # 다음 프레임의 묶음 차례 = 지금 시체들이 처음 나온 차례 (먼저 죽은 쪽이 밑)
	for d in _drops:
		var k := float(d["t"]) / float(d["life"])
		var col: Color = d["color"]
		_stamp(_dots, d["pos"], float(d["r"]) * (1.0 - _b.drop_shrink * k) * DOT_K, float(d["seed"]), Color(col, _b.drop_alpha * (1.0 - k)))  # 붓 먹 방울
	_dots.flush(self, InkPaint.DOT)
	for b in _bits:
		var k := float(b["t"]) / float(b["life"])
		match b["kind"]:
			"smoke":
				_ib.blob(b["pos"], float(b["r"]) * (1.0 + _b.smoke_grow * k), Color(_b.smoke_color, _b.smoke_alpha * (1.0 - k)),
					float(b["seed"]))
			"paper":
				var r := float(b["r"])
				var rot := float(b["rot"])
				for i in 4:
					_quad[i] = (b["pos"] as Vector2) + (PAPER_SHAPE[i] as Vector2).rotated(rot) * r
				_ib.quad(_quad, Color(Ink.PAPER, 1.0 - k))
				var edge := Color(Ink.INK, _b.paper_edge_alpha * (1.0 - k))
				for i in 4:  # 테두리: 네 변을 붓 획으로 (같은 묶음이라 그리는 횟수가 늘지 않는다)
					_ib.stroke(_quad[i], _quad[(i + 1) % 4], _b.paper_edge_width * 2.2, edge)
			"ring":
				_ib.flush(self)  # 선 앞
				Ink.ring(self, b["pos"], float(b["r"]) * lerpf(_b.ring_start_scale, 1.0, k),
					lerpf(_b.ring_width, _b.ring_width_min, k), Color(Ink.GOLD, 1.0 - k))
	_ib.flush(self)
