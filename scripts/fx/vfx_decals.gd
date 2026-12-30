class_name VfxDecals
extends Node2D
## 그려진 기술 이펙트 (물결·번개·유성·꽃잎…): 커지며 돌고, 수명이 다하면 먹 번지듯 사라진다.
## 아래에 더하기 빛(glow) 층을 깐다. 두 층 모두 노드 하나의 _draw (모바일에서 가볍다).
## 모양은 SkillVfxData의 "그림" 묶음, 셰이더 세기·상한은 CombatFeelData.

const SHADER := preload("res://shaders/ink_decal.gdshader")

var feel: CombatFeelData
## {data, pos, rot, spin, size, t, life, bright, glow, layer}
var _items: Array[Dictionary] = []
## 금빛 고리 {pos, r, t, life}
var _rings: Array[Dictionary] = []
## 직선 기술 띠 {tex, a, b, w, t, life, reveal, bright}
var _strips: Array[Dictionary] = []
var _glow: Node2D
## 띠 위 더하기 빛 (StripLightData 흰 심): 부모(띠) 다음에 그려진다.
var _glow_top: Node2D
## 조각 등장·바늘·눈금·베인 자국·모이는 기운 (같은 수묵 셰이더), 바닥 자국 (적 아래).
var pieces: VfxPieces
var ground: VfxGround
## 그림·띠 밑 먹 그림자 (SkillVfxData.ink_shadow, 부모 뒤).
var ink_shadow: VfxInkShadow
## 붓 획 그어짐 칠함 층 (StrokeReveal): 그어짐 영웅의 그림 조각이 나온 뒤 draw_on 동안만 여기서 그려진다.
var _stroke: Node2D
## 결 따라 그어지는 칠함 층 (대장 원소 붓, BossBrush.fan — 가운데서 번지지 않고 차례만). 칠함 차례 세기 ≥ 0이면 그 값 (적 효과 층).
var _sweep: Node2D
var paint_rank: float = -1.0:
	set(v):
		paint_rank = v
		if pieces:
			pieces.paint_rank = v
var _glow_top_drawn: bool = false
## 잡음에 갉히지 않고 알파로 통째 사라지는 그림 층 (SkillVfxData.whole_fade, 12-22 묵포공 벌).
var _whole: VfxWholeFade


func _init(p_feel: CombatFeelData = null) -> void:
	feel = p_feel if p_feel else CombatFeelData.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("noise_tex", InkNoise.texture())  # 모두 같은 잡음 하나 (층마다 새로 만들면 첫 공격에 멈칫, 끊김 12-13)
	mat.set_shader_parameter("edge", feel.decal_edge)
	mat.set_shader_parameter("dissolve_from", feel.decal_dissolve_from)
	mat.set_shader_parameter("edge_ink", feel.decal_edge_ink)
	mat.set_shader_parameter("noise_uv", feel.decal_noise_uv)
	mat.set_shader_parameter("ramp_tex", VfxRamp.atlas())  # 영웅 색 띠 (SkillVfxData.ramp가 있는 그림만)
	mat.set_shader_parameter("ramp_flash", VfxRamp.flash_strength())  # 안 다: 띠 그림이 나올 때 번쩍
	material = mat
	ink_shadow = VfxInkShadow.new()  # 빛 번짐(_glow)보다 먼저 붙여 그 밑에 (둘 다 부모 뒤)
	add_child(ink_shadow)
	_glow = Node2D.new()
	_glow.show_behind_parent = true
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_glow_top = Node2D.new()
	_glow_top.material = add
	_glow_top.draw.connect(_draw_glow_top)
	add_child(_glow_top)
	pieces = VfxPieces.new()
	pieces.paint_rank = paint_rank
	var tinted := mat.duplicate() as ShaderMaterial  # 베인 자국·바늘: 색을 입히는 붓 그림 (움직임 없음)
	tinted.set_shader_parameter("tinted", true)
	pieces.set_ink_material(tinted)
	add_child(pieces)
	pieces.ink_node().draw.connect(_draw_rings)
	ground = VfxGround.new()
	add_child(ground)
	_stroke = Node2D.new()
	_stroke.material = StrokeReveal.decal_material(mat)
	var paint := StrokeReveal.decal_material(mat)  # 두루마리 그림 칠함: 펼침이 자리를 맡으니 가운데 앞머리 없이 차례만
	paint.set_shader_parameter("reveal_radial", false)
	pieces.set_paint_material(paint)
	_stroke.draw.connect(_draw_stroke)
	add_child(_stroke)
	_sweep = Node2D.new()
	_sweep.material = paint
	_sweep.draw.connect(_draw_sweep)
	add_child(_sweep)
	_whole = VfxWholeFade.attach(self, mat)


func count() -> int:
	return _items.size()


func ring_count() -> int:
	return _rings.size()


func strip_count() -> int:
	return _strips.size()


## n개였던 뒤 새로 든 띠를 사임당 칠함 곡선으로 (Feedback.vfx_strip_painted).
func mark_last_eased(n: int) -> void:
	if _strips.size() > n or (n > 0 and not _strips.is_empty()):  # 띠 수 상한에서 앞 띠가 빠져도 새 띠는 끝에
		_strips[-1]["ease"] = true


## 경로 a→b를 따라 그림 띠를 펼친다 (직선 기술·회피 자취). 강화 단계만큼 커지고 밝아진다.
## data가 있으면 그 일렁임·프레임 시트를 쓴다.
func strip(tex: Texture2D, a: Vector2, b: Vector2, width: float, time: float, reveal: float, level_mult: float = 1.0,
		bright: float = 1.0, data: SkillVfxData = null) -> void:
	if tex == null or a.distance_squared_to(b) < 1.0:
		return
	_strips.append({"tex": tex, "a": a, "b": b, "w": width * level_mult, "t": 0.0, "life": maxf(time, 0.01),
		"reveal": maxf(reveal, 0.001), "bright": bright, "data": data})
	while _strips.size() > maxi(feel.max_strips, 1):
		_strips.pop_front()


## 칼질 띠를 사임당 방식으로 (12-18): 칠함 곡선으로 그어지고 판정 순간 가장 굵고 진하며 끝이 가늘게 마른다 (SwingStripData).
func swing(tex: Texture2D, a: Vector2, b: Vector2, width: float, bright: float, sw: SwingStripData,
		data: SkillVfxData = null) -> void:
	var n := _strips.size()
	strip(tex, a, b, width, sw.life(), sw.draw, 1.0, bright, data)  # data = 그림 색 띠 (대장 원소 붓)
	if _strips.size() > n or (n > 0 and _strips[-1]["tex"] == tex):
		_strips[-1]["swing"] = sw


## 기술 데이터의 띠 설정으로 펼친다.
func strip_for(d: SkillVfxData, a: Vector2, b: Vector2, level: int = 0, width: float = -1.0) -> void:
	if d and (d.strip or d.strip_sheet):
		if width > 0.0 and d.strip_light:
			width *= d.strip_light.band_k(level)  # 단계마다 띠 폭 (그림만)
		var n := _strips.size()
		strip(d.strip_at(0.0), a, b, width if width > 0.0 else d.strip_width, d.strip_time, d.strip_reveal,
			1.0 if width > 0.0 else d.size_mult(level), d.bright_for(level), d)
		if _strips.size() > n or (n > 0 and _strips[-1]["data"] == d):
			_strips[-1]["level"] = level  # 띠 빛의 단계 값 (StripLight)
		StripLight.scorch(ink_shadow, d, d.strip_at(0.0), a, b, width if width > 0.0 else d.strip_width * d.size_mult(level))
		if d.has_ink_shadow():  # 띠 밑 먹 그림자 (같은 모양)
			var w := (width if width > 0.0 else d.strip_width * d.size_mult(level)) * d.ink_shadow_size
			ink_shadow.add_strip(d.strip_at(0.0), a, b, w, d.ink_shadow, d.strip_time)
		LookDecor.strip(ink_shadow, d, a, b, width if width > 0.0 else d.strip_width * d.size_mult(level), d.strip_time)  # 기술 모습 성장
		LookDecor.signature(pieces, d, (a + b) * 0.5, a.distance_to(b) * 0.5)  # 4단계 표지 (띠 가운데 둘레)


## 그림 터뜨리기. level = 기술 강화 단계 (클수록 크고 밝고 겹이 많다).
## fit_radius > 0이면 (기술이 판정 반경을 알려 줌) 그림 지름을 판정에 맞춘다 (SkillVfxData.fit_to_hit).
## band_radius > 0이면 고리 띠 두께는 그 반경에 맞췄을 때 그대로 (조각 그림, SkillVfxData.band_inner_uv).
func burst(d: SkillVfxData, pos: Vector2, dir: Vector2 = Vector2.ZERO, level: int = 0, fit_radius: float = 0.0,
		band_radius: float = 0.0) -> void:
	if d == null or not d.has_decal():
		return
	var base_rot := VfxRng.f() * TAU
	if d.decal_upright:
		base_rot = 0.0
	elif d.decal_align and dir.length_squared() > 0.0001:
		base_rot = dir.angle() - deg_to_rad(d.decal_angle_deg)
	var pl := FxCoverage.plan(d, level, fit_radius, pieces.stage, FxCoverage.view_width(self))  # 화면 덮기 상한
	var size := float(pl["size"])
	var bright := d.bright_for(level)
	ground.mark(d, pos, level, float(pl["ground_k"]))
	if not GrowthStep.on(d.decal_from_stage, level):
		return  # 낮은 단계: 바닥 자국만 (본 그림은 짜인 연출 박자가 대신)
	if d.has_ink_shadow():  # 그림 밑 먹 그림자 (같은 모양, 조금 크게; 조각 그림이면 다 모인 모양 한 장)
		ink_shadow.add(d.decal_at(0.0), pos, base_rot, size * d.ink_shadow_size, d.ink_shadow,
			d.decal_time * float(pl["time"]), float(pl["grow"]), StrokeReveal.draw_on_of(d) if BossBrush.sweeps(d) else 0.0,
			false, StrokeReveal.draw_on_of(d) * 0.7 if BossBrush.sweeps(d) else 0.0)  # 붓 그림: 그림자는 70% 그어진 뒤
	LookDecor.burst(ink_shadow, d, pos, base_rot, size, dir, d.decal_time * float(pl["time"]), float(pl["grow"]))  # 기술 모습 성장
	LookDecor.signature(pieces, d, pos, size)  # 기술 모습 성장 4단계 표지
	var pieced := d.piece_count > 0 and not d.whole_fade  # 통째 사라짐 그림은 조각 없이 한 장 (12-22)
	if pieced:  # 조각으로 펼침 (한 장 통째 대신)
		if band_radius > 0.0 and size > 0.0:
			pl["band_k"] = d.fitted_size(band_radius) / size
		pieces.pieces(d, pos, dir, level, size, pl)
	for i in (0 if pieced else (maxi(d.layers_for(level), 1) if d.whole_fade else d.layers_for(level))):
		_items.append({"data": d, "pos": pos, "aim": dir.angle(), "rot": base_rot + feel.decal_layer_turn * i,
			"spin": d.decal_spin * (1.0 if i % 2 == 0 else -1.0), "size": size * pow(feel.decal_layer_shrink, i),
			"t": 0.0, "life": d.decal_time * float(pl["time"]), "bright": bright, "grow": BossBrush.grow_of(d, StrikePeak.grow_of(d, float(pl["grow"]))),
			"glow_k": pl["glow_k"], "glow": VfxRamp.glow_of(d.ramp, d.glow_for(level)) * float(pl["light"]) if i == 0 else 0.0,
			"shape": float(pl["light"]) if i == 0 else 0.0})  # 안 다 모양 빛: 첫 겹에만, 화면 덮기 빛 상한(light) 따라
	if d.ring_for(level):
		if pl.get("exact", false):  # 판정 끝에 고정한 그림: 금빛 고리도 칠해진 둘레 그대로 (커지지도 눌리지도 않음)
			_rings.append({"pos": pos, "r": size * d.art_fill * 0.5, "t": 0.0, "life": feel.flourish_ring_time, "exact": true})
		else:
			_rings.append({"pos": pos, "r": size * feel.flourish_ring_scale, "t": 0.0, "life": feel.flourish_ring_time})
		while _rings.size() > maxi(feel.max_flourish_rings, 0):
			_rings.pop_front()
	while _items.size() > maxi(feel.max_decals, 1):
		_items.pop_front()


## 그릴 지름: 판정 반경을 알면 거기에 맞추고, 모르면 데이터 크기 × 강화 배율.
static func fit_size(d: SkillVfxData, level: int, fit_radius: float) -> float:
	if fit_radius > 0.0 and d.fit_to_hit:  # 성장 단계면 판정(반경)이 이미 단계 배율로 커져 있다 (SkillGrowthData.scaled_def)
		return d.fitted_size(fit_radius)
	return d.decal_size * d.size_mult(level)


func _process(delta: float) -> void:
	step(delta)
	var busy := not _items.is_empty() or not _strips.is_empty()  # 띠도 이 층들에 그려질 수 있어 함께 본다 (20.13 합침)
	redraw_if(self, busy)
	redraw_if(_glow, busy)
	if not _strips.is_empty() or _glow_top_drawn:
		_glow_top.queue_redraw()  # 띠가 있을 때만 (없으면 마지막 한 번 지우기)
		_glow_top_drawn = not _strips.is_empty()
	redraw_if(_stroke, busy)
	redraw_if(_sweep, busy)
	redraw_if(_whole, busy)
	pieces.rings_busy = not _rings.is_empty()  # 붓 고리는 조각 층의 먹 노드에 그린다 (자식 VfxPieces가 다음에 돈다)


## 그릴 것이 있을 때, 또는 방금 다 사라져 한 번 지울 때만 다시 그린다 (빈 층은 _draw를 부르지 않는다, 끊김 12-18).
## 다시 그리지 않은 층은 마지막 그림을 그대로 둔다 — 비었던 층이면 빈 그대로.
static func redraw_if(n: CanvasItem, busy: bool) -> void:
	if busy:
		n.queue_redraw()
		n.set_meta(&"_redraw_busy", true)
	elif n.has_meta(&"_redraw_busy"):
		n.queue_redraw()
		n.remove_meta(&"_redraw_busy")


func step(delta: float) -> void:
	var i := _items.size() - 1
	while i >= 0:
		var it := _items[i]
		it["t"] = float(it["t"]) + delta
		if float(it["t"]) >= float(it["life"]):
			_items.remove_at(i)
		else:
			it["rot"] = float(it["rot"]) + float(it["spin"]) * delta
		i -= 1
	i = _strips.size() - 1
	while i >= 0:
		_strips[i]["t"] = float(_strips[i]["t"]) + delta
		if float(_strips[i]["t"]) >= float(_strips[i]["life"]):
			_strips.remove_at(i)
		i -= 1
	i = _rings.size() - 1
	while i >= 0:
		_rings[i]["t"] = float(_rings[i]["t"]) + delta
		if float(_rings[i]["t"]) >= float(_rings[i]["life"]):
			_rings.remove_at(i)
		i -= 1


## 0~1 진행, 크기, 남은 수명(셰이더의 번짐 기준).
func _shape(it: Dictionary) -> Vector3:
	var d: SkillVfxData = it["data"]
	var k := float(it["t"]) / float(it["life"])
	var s := float(it["size"]) * lerpf(1.0, float(it.get("grow", d.decal_grow)), 1.0 - pow(1.0 - k, 2.0))
	var owned := StrokeReveal.owns(d)
	var appear := 1.0 if owned else minf(float(it["t"]) / maxf(d.decal_fade_in, 0.001), 1.0)  # 그어짐: 커지며 나타나지 않고 칠해진다
	var shown := StrokeReveal.painted(d, float(it["t"]), StrokeReveal.draw_on_of(d)) if owned else appear  # 빛 번짐은 칠한 만큼 (첫 틀에 가득 뜨지 않게, 사임당 12-16)
	return Vector3(k, s * lerpf(0.6, 1.0, appear), StrikeLead.left(it, k) * shown)


func _draw() -> void:
	var feet := BossClearView.feet(self)  # 우두머리 발밑 고리를 오래 덮지 않게 (BossClearView)
	for it in _items:
		if not (it["data"] as SkillVfxData).whole_fade:  # 통째 사라짐 그림은 _whole 층 (VfxWholeFade)
			draw_item(self, it, feet)
	for s in _strips:
		_draw_strip(s)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 그림 하나 (to = 이 층 또는 _whole 층). feet = 우두머리 발밑 (BossClearView).
func draw_item(to: CanvasItem, it: Dictionary, feet: Array) -> void:
	var d: SkillVfxData = it["data"]
	var sh := _shape(it)
	if not feet.is_empty():
		sh.z *= minf(BossClearView.decal_alpha(it["pos"], BossClearView.cover_size(d, sh.y), StrikeLead.since(it), feet, BossInk.data(), d.band_inner_uv),
			BossClearView.body_alpha(it["pos"], BossClearView.cover_size(d, sh.y), StrikeLead.since(it), BossClearView.bodies(self), BossInk.data(), d.band_inner_uv))
	if StrokeReveal.wants(d, float(it["t"])):
		return  # 칠함 층에서 (_draw_stroke)
	var tex := d.decal_at(float(it["t"]))
	if tex == null:
		return
	to.draw_set_transform_matrix(VfxLongDecal.place(it) * Transform2D(float(it["rot"]), Vector2.ZERO))
	to.draw_texture_rect(tex, Rect2(Vector2.ONE * -sh.y * 0.5, Vector2.ONE * sh.y), false, d.ink_color(float(it["bright"]), sh.z))


## 칠함 층: 나온 지 draw_on이 안 된 그어짐 그림 조각 (꼭짓점 알파 = 칠함 진행, ink_decal reveal_mode).
func _draw_stroke() -> void:
	StrokeReveal.sync_paint(_stroke.material as ShaderMaterial, paint_rank)  # 화가 차례 (사임당: 가지 먼저 꽃 나중)
	for it in _items:
		var d: SkillVfxData = it["data"]
		var t := float(it["t"])
		if not StrokeReveal.wants(d, t) or BossBrush.sweeps(d):
			continue
		var tex := d.decal_at(t)
		if tex == null: continue
		var sh := _shape(it)
		_stroke.draw_set_transform_matrix(VfxLongDecal.place(it) * Transform2D(float(it["rot"]), Vector2.ZERO))
		_stroke.draw_texture_rect(tex, Rect2(Vector2.ONE * -sh.y * 0.5, Vector2.ONE * sh.y), false,
			d.ink_color(float(it["bright"]), StrokeReveal.painted(d, t, StrokeReveal.draw_on_of(d))))
	_stroke.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 결 칠함 층: 나온 지 draw_on이 안 된 결 그림 (대장 원소 붓, 앞끝 먹부터 달려감).
func _draw_sweep() -> void:
	StrokeReveal.sync_paint(_sweep.material as ShaderMaterial, paint_rank)
	for it in _items:
		var d: SkillVfxData = it["data"]
		var t := float(it["t"])
		if BossBrush.sweeps(d) and StrokeReveal.wants(d, t):
			_sweep.draw_set_transform_matrix(VfxLongDecal.place(it))
			BossBrush.fan(_sweep.get_canvas_item(), d.decal_at(t), d, Vector2.ZERO, _shape(it).y, float(it["rot"]),
				StrokeReveal.painted(d, t, StrokeReveal.draw_on_of(d)), d.ink_color(float(it["bright"]), 1.0))


## 금빛 고리는 색을 입히는 층(VfxPieces 먹 층)에 그린다 (움직이는 그림 셰이더는 밝기만 쓰므로).
func _draw_rings() -> void:
	var ink := pieces.ink_node()
	for r in _rings:  # 붓 고리 그림 한 장 (GDScript 배열을 매 프레임 만들지 않음), 세로로 눌러 바닥에 깐 고리
		var k := float(r["t"]) / float(r["life"])
		var exact: bool = r.get("exact", false)
		ink.draw_set_transform(r["pos"], 0.0, Vector2(1.0, 1.0 if exact else feel.flourish_ring_squash))
		var rad := float(r["r"]) * (1.0 if exact else 0.5 + k)  # 붓 고리 그림 (선 고리 없음)
		ink.draw_texture_rect(InkPaint.RING, Rect2(-rad, -rad, rad * 2.0, rad * 2.0), false, Color(Ink.GOLD, 1.0 - k))  # 가는 붓 고리 (brush_ring은 띠가 반지름의 40%라 원판처럼 보임, 검토 8f1c1cbf)
	ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 앞으로 펼쳐지는 띠를 조각으로: 펼쳐지는 머리는 굵게 부풀고, 꼬리부터 먹으로 번져 사라진다
## (한 장이 통째로 밀려 나가 보이지 않게). 조각 수는 SkillStageFeel.strip_slices.
func _draw_strip(s: Dictionary) -> void:
	var st := pieces.stage
	var data: SkillVfxData = s["data"]
	var tex: Texture2D = s["tex"]
	if data and data.strip_sheet:
		tex = data.strip_at(float(s["t"]))
	var a: Vector2 = s["a"]
	var d: Vector2 = (s["b"] as Vector2) - a
	var t := float(s["t"])
	var sw: SwingStripData = s.get("swing")
	var k := sw.shown(t) if sw else minf(t / float(s["reveal"]), 1.0)
	if s.get("ease", false):  # 사임당 칠함 곡선: 빨리 긋고 끝에서 느려짐
		k = StrokeReveal.ease_out(k)
	var life := sw.alive(t) if sw else 1.0 - t / float(s["life"])
	var w := float(s["w"]) * (sw.volume(t) * sw.width_k if sw else 1.0)
	var br := float(s["bright"]) * (sw.ink(t) * sw.bright_k if sw else 1.0)
	var lead := sw.tail_lead if sw else st.strip_tail_lead
	var n := maxi(sw.slices if sw else st.strip_slices, 1)
	var seed := int(absf(a.x) * 7.0 + absf(a.y) * 13.0)  # 칼질 띠: 띠마다 다르게 갉아짐
	var shown := d.length() * k
	var tw := float(tex.get_width())
	draw_set_transform(a, d.angle(), Vector2(1.0, float(s.get("flip", 1.0))))  # -1 = 흔들림을 거꾸로 (StripWeight)
	if sw and (sw.joined or sw.fine > 0):
		(StripFine.draw if sw.fine > 0 else BossBrush.ribbon).call(get_canvas_item(), tex, d.length(), k, w, sw, t, seed, data.ink_color(br, 1.0) if data else Color(br, 0.0, 0.0))
		return
	for i in n:
		var u0 := float(i) / n  # 보이는 길이 중 이 조각의 시작 (0 = 꼬리)
		var u1 := float(i + 1) / n
		var head := u1  # 머리 쪽일수록 늦게 사라지고 펼쳐질 때 부푼다
		var alpha := sw.slice_alpha(t, head, seed + i) if sw else clampf(life * (1.0 + lead) - (1.0 - head) * lead, 0.0, 1.0)
		if alpha <= 0.0:
			continue
		var swell := 1.0 + st.strip_head_swell * (1.0 - k) * head
		var ww := w * (sw.profile((u0 + u1) * 0.5 * k) * lerpf(0.45, 1.0, alpha) * sw.head_cap((u0 + u1) * 0.5) if sw else swell * lerpf(0.75, 1.0, head))
		for c in StripTip.cuts(u0, u1, shown, d.length()):  # 곁 모드: 띠 끝을 옅게 (그 밖엔 토막 하나 = 예전 그대로)
			draw_texture_rect_region(tex, Rect2(shown * c[0], -ww * 0.5, shown * (c[1] - c[0]) + 1.0, ww),
				Rect2(tw * (1.0 - k) + tw * k * c[0], 0.0, tw * k * (c[1] - c[0]), tex.get_height()),
				data.ink_color(br, alpha * c[2]) if data else Color(br, 0.0, 0.0, alpha * c[2]))


func _draw_glow() -> void:
	var dot0 := VfxTextures.brush_glow()
	for s in _strips:  # 띠 양옆 빛 번짐 (StripLightData, 띠 밑)
		StripLight.draw_bleed(_glow, s, dot0)
	for it in _items:  # 안 다: 그림 모양대로 번지는 빛 (먼저 한꺼번에 — 같은 그림끼리 묶이게, 둥근 빛과 번갈지 않게)
		var d: SkillVfxData = it["data"]
		var sk := float(it.get("shape", 0.0))
		if d.ramp == null or d.ramp.shape_glow <= 0.0 or sk <= 0.0:
			continue
		var tex := d.decal_at(float(it["t"]))
		if tex == null:
			continue
		var sh := _shape(it)
		var gs := sh.y * 1.08
		_glow.draw_set_transform(it["pos"], float(it["rot"]), Vector2.ONE)
		_glow.draw_texture_rect(tex, Rect2(-Vector2.ONE * gs * 0.5, Vector2.ONE * gs), false,
			Color(d.ramp.shape_glow_color, minf(d.ramp.shape_glow * sk * sh.z, 1.0)))
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var dot := dot0  # 매끈한 원 대신 붓 번짐 (그림과 같이 돈다)
	for it in _items:
		var g := float(it["glow"])
		if g <= 0.0:
			continue
		var d: SkillVfxData = it["data"]
		var sh := _shape(it)
		var s := sh.y * float(it.get("glow_k", d.glow_size))
		_glow.draw_set_transform(it["pos"], float(it["rot"]), Vector2.ONE)
		_glow.draw_texture_rect(dot, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false,
			Color(VfxRamp.glow_color_of(d.ramp, d.glow_color), g * sh.z))
	_glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 띠 위 흰 심 (StripLightData).
func _draw_glow_top() -> void:
	for s in _strips:
		StripLight.draw_core(_glow_top, s)
