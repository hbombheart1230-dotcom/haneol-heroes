class_name VfxPieces
extends Node2D
## 기술 그림 연출 (SkillVfxData "연출" 묶음): 그림 한 장을 그대로 내보내지 않고
##   조각 등장 — 부채꼴 조각이 시작 방향부터 차례로 튀어나와 자리 잡고 (감겨 들며 멈춤) → 다 모이면 번쩍 →
##   먹으로 번지며 조각이 바깥으로 흩어진다.
##   바늘·눈금 — 해시계 그림자 바늘이 한 바퀴 돌고, 지나는 눈금마다 번쩍인다.
##   베인 자국 — 맞은 적마다 초승달 붓 획이 긋고 번진다.
##   모이는 기운 — 지연 기술의 예고 (바깥에서 가운데로 빨려 드는 빛 줄기).
## VfxDecals의 수묵 번짐 셰이더를 같이 쓰고(use_parent_material), 빛은 더하기 층 하나에 그린다.
## 그릴 때 배열을 새로 만들지 않는다 (조각 다각형 버퍼를 한 번 만들어 채워 쓴다). 상한은 SkillStageFeel.

## 지금 부르는 판에서 함께 도는 바늘 수 (해시계 거듭 쓸기, 고르게 벌어진다). 부르는 쪽이 앞뒤로 되돌린다 (FxCoverage.cap_k처럼).
static var hands_n := 1
var stage: SkillStageFeel
## 조각 묶음 {data, pos, rot, start, size, t, life, bright}
var _sets: Array[Dictionary] = []
## 데이터별 마지막으로 그린 판 지름 (눈금 고리를 실제 판에 맞춘다).
var _last_size: Dictionary = {}
## 바늘 {data, pos, start, r, t, sweep, life}
var _hands: Array[Dictionary] = []
var _hands_was := 0  # 바로 앞 판의 바늘 수
## 눈금·번쩍임 빛 {pos, size, color, t, life, star}
var _glints: Array[Dictionary] = []
## 4단계 표지 빛 (LookDecor.signature) — 눈금 빛과 상한을 따로 (세종 별 여러 번이 해시계 눈금을 밀어내지 않게)
var _sigs: Array[Dictionary] = []
const SIG_CAP := 36
## 베인 자국 {pos, rot, size, color, t, life}
var _marks: Array[Dictionary] = []
## 모이는 기운 {from, to, size, color, t, life}
var _gather: Array[Dictionary] = []
var _glow: Node2D
var _sig_ink: Node2D
## 색을 입히는 붓 그림 층 (베인 자국·바늘·금빛 고리): 같은 수묵 셰이더의 tinted 판.
var _ink: Node2D
## 조각 묶음 그리기와 그 버퍼 (VfxPiecesDraw, 한 번 만들어 채워 쓴다).
var _drawer: VfxPiecesDraw
## 기술 모습 성장 조각 꾸밈 (LookDecor.piece: 먹 번짐·꼬리·금선): 조각 뒤, 셰이더 없는 단색. 꾸밈이 없으면 비어 있다.
var decor: Node2D
var _paint: Node2D
## 두루마리 칠함 층 (한지 먼저: reveal_paper_first).
var _paint_scroll: Node2D
## 부모 VfxDecals의 붓 고리가 먹 노드(_ink)에 그려지는 중 (부모가 매 틱 먼저 넣는다).
var rings_busy: bool = false
## 칠함 차례 세기 ≥ 0이면 그 값 (적 효과 층: 대장 원소 붓, BossBrush.rank).
var paint_rank: float = -1.0


func _init(p_stage: SkillStageFeel = null) -> void:
	stage = p_stage if p_stage else SkillStageFeel.get_default()
	use_parent_material = true
	_drawer = VfxPiecesDraw.new(stage.piece_arc_steps)
	_glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_ink = Node2D.new()
	_ink.draw.connect(_draw_ink)
	add_child(_ink)
	_sig_ink = Node2D.new()  # 4단계 먹 표지 (보통 섞기: 밝은 바탕에서도 보이게)
	_sig_ink.draw.connect(_draw_sig_ink)
	add_child(_sig_ink)
	decor = Node2D.new()
	decor.show_behind_parent = true
	add_child(decor)
	_paint = Node2D.new()  # 조각 그림 칠함 층 (StrokeReveal 화가 차례, 사임당 12-16): 재질은 VfxDecals가 (set_paint_material)
	_paint.draw.connect(_draw_paint.bind(false))
	add_child(_paint)
	_paint_scroll = Node2D.new()
	_paint_scroll.draw.connect(_draw_paint.bind(true))
	add_child(_paint_scroll)


## 칠함 재질 (조각은 짙은 먹 → 색 → 빛, 두루마리는 한지 → 먹 선 → 색).
func set_paint_material(m: ShaderMaterial) -> void:
	_paint.material = m
	var sm := m.duplicate() as ShaderMaterial
	sm.set_shader_parameter("reveal_paper_first", true)
	_paint_scroll.material = sm


func set_ink_material(m: Material) -> void:
	_ink.material = m


func ink_node() -> Node2D:
	return _ink


func set_count() -> int:
	return _sets.size()


func hand_count() -> int:
	return _hands.size()


func glint_count() -> int:
	return _glints.size()


func sig_count() -> int:
	return _sigs.size()


func ink_sig_count() -> int:
	return _sigs.filter(func(g: Dictionary) -> bool: return g["ink"]).size()


func mark_count() -> int:
	return _marks.size()


func gather_count() -> int:
	return _gather.size()


## 오래된 것부터 지워 상한을 지킨다.
static func _cap(list: Array[Dictionary], n: int) -> void:
	while list.size() > maxi(n, 0):
		list.pop_front()


## 그림을 조각으로 펼친다. dir = 시작 방향 (없으면 위).
## size > 0이면 그 지름 (판정에 맞춘 크기), 아니면 데이터 크기 × 강화 배율.
## pl: FxCoverage.plan (화면 덮기 상한: 커지는 배율·빛·시간·가운데 비움). 비면 데이터 그대로.
func pieces(d: SkillVfxData, pos: Vector2, dir: Vector2, level: int, size: float = 0.0, pl: Dictionary = {}) -> void:
	if d == null or not d.has_decal() or d.piece_count <= 0:
		return
	if size <= 0.0:
		size = d.decal_size * d.size_mult(level)
	var start := dir.angle() if dir.length_squared() > 0.0001 else -PI * 0.5
	var rot := start - deg_to_rad(d.decal_angle_deg) if d.decal_align else VfxRng.f() * TAU
	if d.decal_upright:
		rot = 0.0
	var light := float(pl.get("light", 1.0))
	var life := maxf(d.decal_time * float(pl.get("time", 1.0)), d.piece_sweep + stage.piece_settle + 0.25)
	_sets.append({"data": d, "pos": pos, "rot": rot, "start": start, "size": size, "grow": BossBrush.grow_of(d, pl.get("grow", d.decal_grow)),
		"glow_k": pl.get("glow_k", d.glow_size), "flash_k": pl.get("flash_k", stage.flash_scale * 1.3),
		"flash": d.piece_flash * light, "core": pl.get("core", 1.0), "band_k": pl.get("band_k", 1.0),
		"scatter": d.wide_scatter * SkillRows.wide_of(level) if SkillRows.packed(level) else 0.0,
		"t": 0.0, "life": life, "bright": d.bright_for(level), "glow": d.glow_for(level) * light,
		"share": GrowthStep.k(d.piece_share_by_stage, level)})
	_cap(_sets, stage.max_piece_sets)
	_last_size[d] = size
	if d.sweep_hand and GrowthStep.on(d.hand_from_stage, level):
		for i in hands_n:
			_hands.append({"data": d, "pos": pos, "start": start + TAU * i / hands_n, "r": size * d.hand_length,
				"t": 0.0, "sweep": maxf(d.piece_sweep, 0.01), "life": d.piece_sweep + stage.hand_linger})
		_cap(_hands, maxi(stage.max_hands, hands_n + _hands_was))  # 이어 쓴 앞 판의 바늘은 다 돌 때까지
		_hands_was = hands_n


## 눈금 하나 번쩍 (해시계 바늘이 지날 때, SweepRun.on_tick). i번째 / n개, 시작 방향 start.
func tick_glint(d: SkillVfxData, center: Vector2, start: float, i: int, level: int) -> void:
	if d == null or d.tick_count <= 0 or not GrowthStep.on(d.tick_from_stage, level):
		return
	var a := start + d.piece_dir * TAU * float(i) / float(d.tick_count)
	var r := float(_last_size.get(d, d.decal_size * d.size_mult(level))) * d.tick_ring  # 실제로 그린 판 크기 (화면 상한 반영)
	glint(center + Vector2.from_angle(a) * r, d.tick_size * d.size_mult(level), d.tick_color, true)


## life > 0이면 그 초 동안 (기술 모습 성장 4단계 표지, LookDecor.signature), 아니면 눈금 번쩍 시간.
## ink = 먹 점 (보통 섞기 층, 4단계 표지만).
func glint(pos: Vector2, size: float, color: Color, star: bool = false, life: float = -1.0, ink: bool = false) -> void:
	var g := {"pos": pos, "size": size, "color": color, "t": 0.0, "life": life if life > 0.0 else stage.tick_time, "star": star, "ink": ink}
	if life > 0.0:
		_sigs.append(g)
		_cap(_sigs, SIG_CAP)
	else:
		_glints.append(g)
		_cap(_glints, stage.max_ticks)


## 맞은 자리 베인 자국 (맞은 방향에 가로로).
func hit_mark(d: SkillVfxData, pos: Vector2, dir: Vector2, level: int) -> void:
	if d == null or d.hit_mark_size <= 0.0:
		return
	var a := dir.angle() if dir.length_squared() > 0.0001 else VfxRng.f() * TAU
	_marks.append({"pos": pos, "rot": a + PI * 0.5 + VfxRng.range_f(-0.35, 0.35), "size": d.hit_mark_size * d.size_mult(level),
		"color": d.hit_mark_color, "t": 0.0, "life": maxf(d.hit_mark_time, 0.05)})
	_cap(_marks, stage.max_hit_marks)


## 예고: 바깥에서 가운데로 빨려 드는 기운 (gather_time초).
func gather(d: SkillVfxData, pos: Vector2, level: int) -> void:
	if d == null or d.gather_time <= 0.0 or d.gather_count <= 0:
		return
	var n := roundi(d.gather_count * float(d.count_for(level)) / maxf(float(d.count), 1.0)) if d.count > 0 else roundi(d.gather_count * (1.0 + d.level_count * d.level_of(level)))
	for i in n:
		var a := TAU * float(i) / float(n) + VfxRng.range_f(-0.3, 0.3)
		var r := d.gather_radius * d.size_mult(level) * VfxRng.range_f(0.7, 1.15)
		_gather.append({"from": pos + Vector2.from_angle(a) * r, "to": pos, "size": VfxRng.range_f(28.0, 46.0),
			"color": d.gather_color, "t": -VfxRng.f() * d.gather_time * 0.35, "life": d.gather_time})
	_cap(_gather, stage.max_gather)


func _process(delta: float) -> void:
	step(delta)
	var sets := not _sets.is_empty()
	VfxDecals.redraw_if(self, sets)
	VfxDecals.redraw_if(_glow, sets or not (_glints.is_empty() and _sigs.is_empty() and _gather.is_empty()))
	VfxDecals.redraw_if(_ink, rings_busy or not (_hands.is_empty() and _marks.is_empty()))
	VfxDecals.redraw_if(_paint, sets)
	VfxDecals.redraw_if(_paint_scroll, sets)
	VfxDecals.redraw_if(_sig_ink, not _sigs.is_empty())


func step(delta: float) -> void:
	_age(_sets, delta)
	_age(_hands, delta)
	_age(_glints, delta)
	_age(_sigs, delta)
	_age(_marks, delta)
	_age(_gather, delta)


static func _age(list: Array[Dictionary], delta: float) -> void:
	var i := list.size() - 1
	while i >= 0:
		var it := list[i]
		it["t"] = float(it["t"]) + delta
		if float(it["t"]) >= float(it["life"]):
			list.remove_at(i)
		i -= 1


## 조각 i의 등장 진행 (0 = 아직, 1 = 자리 잡음). 순수 계산 (테스트).
static func piece_progress(t: float, i: int, n: int, sweep: float, settle: float) -> float:
	var at := sweep * float(i) / float(maxi(n, 1))
	if t < at:
		return 0.0
	return clampf((t - at) / maxf(settle, 0.001), 0.0, 1.0)


func _draw() -> void:
	RenderingServer.canvas_item_clear(decor.get_canvas_item())  # 조각 꾸밈은 조각과 같은 틀에 다시 채운다
	for st in _sets:
		if not _painting(st):
			_drawer.draw_set(self, st)  # 조각·띠·두루마리 (VfxPiecesDraw)


## 칠하는 중인 조각 묶음 (나온 지 StrokeReveal.pieces_on초 안, 칠함 재질이 있을 때 — 사임당 매화·풀벌레 고리·두루마리).
func _painting(st: Dictionary) -> bool:
	return _paint.material != null and float(st["t"]) < StrokeReveal.pieces_on(st["data"])


func _draw_paint(scroll: bool) -> void:
	var layer := _paint_scroll if scroll else _paint
	StrokeReveal.sync_paint(layer.material as ShaderMaterial, paint_rank)
	for st in _sets:
		var d: SkillVfxData = st["data"]
		if _painting(st) and not scroll and BossBrush.sweeps(d):  # 대장 원소 붓: 조각 대신 결 따라 한 획
			var t := float(st["t"])
			var size := float(st["size"]) * lerpf(1.0, float(st["grow"]), 1.0 - pow(1.0 - t / float(st["life"]), 2.0))
			BossBrush.fan(layer.get_canvas_item(), d.decal_at(t), d, st["pos"], size, float(st["rot"]),
				StrokeReveal.painted(d, t, StrokeReveal.pieces_on(d)), d.ink_color(float(st["bright"]), 1.0), float(st["start"]))
		elif _painting(st) and (d.piece_mode == SkillVfxData.PieceMode.SCROLL) == scroll:
			_drawer.draw_set(self, st, layer, StrokeReveal.painted(d, float(st["t"]), StrokeReveal.pieces_on(d)))


## 4단계 먹 표지: 붓 먹 점이 번지며 옅어짐 (빛 층과 같은 크기 흐름).
func _draw_sig_ink() -> void:
	var tex := VfxTextures.brush(SkillVfxData.Shape.SPLAT)
	for g in _sigs:
		if not g["ink"]:
			continue
		var k := float(g["t"]) / float(g["life"])
		var s := float(g["size"]) * (0.6 + 0.6 * sin(minf(k * 2.0, 1.0) * PI * 0.5))
		var c: Color = g["color"]
		_sig_ink.draw_set_transform(g["pos"], float(g["size"]) * 0.37, Vector2.ONE)  # 점마다 다른 각도 (크기에서, 흔들림 없이)
		_sig_ink.draw_texture_rect(tex, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(c, c.a * (1.0 - k * k)))
	_sig_ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ink() -> void:
	var needle := VfxTextures.get_texture(SkillVfxData.Shape.SHARD)  # 양끝이 가는 그림자 바늘 (먹 셰이더가 갉음)
	for h in _hands:
		_draw_hand(h, needle)
	var cres := Feedback.feel_data().crescent_art
	for m in _marks:
		if cres == null:
			break
		var k := float(m["t"]) / float(m["life"])
		var drawn := minf(k / maxf(stage.hit_mark_draw, 0.01), 1.0)
		var s := float(m["size"])
		var c: Color = m["color"]
		_ink.draw_set_transform(m["pos"], float(m["rot"]), Vector2(lerpf(0.25, 1.1, 1.0 - pow(1.0 - drawn, 3.0)), 1.0))
		_ink.draw_texture_rect(cres, Rect2(-s * 0.5, -s * stage.hit_mark_thickness * 0.5, s, s * stage.hit_mark_thickness),
			false, Color(c.r, c.g, c.b, c.a * (1.0 - k)))
	_ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_hand(h: Dictionary, stroke: Texture2D) -> void:
	if stroke == null:
		return
	var d: SkillVfxData = h["data"]
	var t := float(h["t"])
	var swept := minf(t / float(h["sweep"]), 1.0)
	var fade := 1.0 - maxf(t - float(h["sweep"]), 0.0) / maxf(stage.hand_linger, 0.01)
	var a := float(h["start"]) + d.piece_dir * TAU * swept
	var r := float(h["r"])
	var art := d.hand_art  # 그려 넣은 바늘이 있으면 그것 (색 그대로), 없으면 코드 바늘을 그림자 색으로
	var tex := art if art else stroke
	var hw := r * 1.15 * art.get_height() / maxf(art.get_width(), 1.0) if art else d.hand_width
	var tint := Color.WHITE if art else d.hand_color
	for g in range(stage.hand_ghosts, -1, -1):  # 잔상(옅게) → 바늘(진하게)
		var ga := a - d.piece_dir * stage.hand_ghost_gap * g
		var alpha := d.hand_color.a * fade * (1.0 - float(g) / float(stage.hand_ghosts + 1))
		_ink.draw_set_transform(h["pos"], ga, Vector2.ONE)
		_ink.draw_texture_rect(tex, Rect2(-r * 0.15, -hw * 0.5, r * 1.15, hw), false, Color(tint.r, tint.g, tint.b, alpha))
	_ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_glow() -> void:
	var dot := VfxTextures.brush_glow()  # 바닥 빛·번쩍·반짝임·모이는 기운: 코드 도형 대신 붓 그림 (VfxBrushParts)
	var star := VfxTextures.brush(SkillVfxData.Shape.STAR)
	var shard := VfxTextures.brush(SkillVfxData.Shape.SHARD)
	for st in _sets:  # 안 다: 조각이 모인 그림 모양대로 번지는 빛 (조각 그림과 같은 각도·크기, 먼저 한꺼번에)
		_shape_glow(st)
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for st in _sets:  # 바닥 빛 (조각이 모이는 만큼) + 다 모인 순간 번쩍
		var d: SkillVfxData = st["data"]
		var t := float(st["t"])
		var k := t / float(st["life"])
		var gathered := clampf(t / maxf(d.piece_sweep, 0.001), 0.0, 1.0)
		var since := t - d.piece_sweep
		var f := 1.0 - since / stage.flash_time if since >= 0.0 and since <= stage.flash_time else 0.0
		var a := float(st["glow"]) * gathered * (1.0 - k) + float(st["flash"]) * f
		if a <= 0.0:
			continue
		var s := float(st["size"]) * lerpf(float(st["glow_k"]), float(st["flash_k"]), f)
		_glow.draw_texture_rect(dot, Rect2(st["pos"] - Vector2.ONE * s * 0.5, Vector2.ONE * s), false,
			Color(d.glow_color, minf(a, 1.0)))
	for g in _glints + _sigs:
		if g["ink"]:
			continue
		var k := float(g["t"]) / float(g["life"])
		var s := float(g["size"]) * (0.6 + 0.6 * sin(minf(k * 2.0, 1.0) * PI * 0.5))
		var c: Color = g["color"]
		_glow.draw_set_transform(g["pos"], k * 1.5, Vector2.ONE)
		_glow.draw_texture_rect(star if g["star"] else dot, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false,
			Color(c, c.a * (1.0 - k)))
	for q in _gather:
		var t := float(q["t"])
		if t < 0.0:
			continue
		var k := t / float(q["life"])
		var e := k * k  # 점점 빨라지며 빨려 듦
		var from: Vector2 = q["from"]
		var to: Vector2 = q["to"]
		var p := from.lerp(to, e)
		var s := float(q["size"]) * (1.0 - 0.5 * k)
		var c: Color = q["color"]
		_glow.draw_set_transform(p, (to - from).angle(), Vector2(1.0 + 2.0 * k, 0.5))
		var sh := s * shard.get_height() / maxf(shard.get_width(), 1.0)  # 그림 비율대로 (곧은 획은 가늘다, 검토)
		_glow.draw_texture_rect(shard, Rect2(-s * 0.5, -sh * 0.5, s, sh), false,
			Color(c, c.a * minf(k * 3.0, 1.0)))
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 안 다 모양 빛 한 장: VfxPiecesDraw.draw_set과 같은 각도(rot, 모이며 도는 몫 포함)·크기(grow)로, 화면 덮기 빛(flash 몫) 따라.
func _shape_glow(st: Dictionary) -> void:
	var d: SkillVfxData = st["data"]
	if d.ramp == null or d.ramp.shape_glow <= 0.0 or d.piece_mode == SkillVfxData.PieceMode.SCROLL:
		return
	var t := float(st["t"])
	var tex := d.decal_at(t)
	if tex == null:
		return
	var k := t / float(st["life"])
	var all_in := clampf(t / maxf(d.piece_sweep + stage.piece_settle, 0.001), 0.0, 1.0)
	var rot := float(st["rot"]) - d.piece_dir * d.piece_spin_in * pow(1.0 - all_in, 3.0)
	var size := float(st["size"]) * lerpf(1.0, float(st["grow"]), 1.0 - pow(1.0 - k, 2.0)) * 1.08
	var gathered := clampf(t / maxf(d.piece_sweep, 0.001), 0.0, 1.0)
	var light := clampf(float(st["flash"]) / maxf(d.piece_flash, 0.001), 0.0, 1.0) if d.piece_flash > 0.0 else 1.0
	var a := minf(d.ramp.shape_glow * gathered * (1.0 - k) * light, 1.0)
	if a <= 0.0:
		return
	_glow.draw_set_transform(st["pos"], rot, Vector2.ONE)
	_glow.draw_texture_rect(tex, Rect2(-Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(d.ramp.shape_glow_color, a))
