class_name FxWarmupLayer
extends Node2D
## 예열 그리기 (FxWarmup): 모은 그림을 효과가 쓰는 재질마다(그냥·더하기 빛·수묵 셰이더 둘) 사각형·다각형·선으로
## 거의 투명하게 frames프레임 그리고 사라진다. 셰이더 갈래 컴파일·텍스처 첫 사용·글꼴 크기 그리기를 판 시작 때 치른다.
## 화면 안(카메라 가운데)에 그려야 잘리지 않는다 (화면 밖은 그리기에서 빠진다). 3D 화면에서도 같은 2D 효과 층이다.

const INK_DECAL := preload("res://shaders/ink_decal.gdshader")
const INK_VFX := preload("res://shaders/ink_vfx.gdshader")
const ENEMY_RIM := preload("res://shaders/enemy_rim.gdshader")
const ENEMY_LIVE := preload("res://shaders/enemy_live.gdshader")  # 3D 우두머리 (등장 순간 첫 컴파일 방지)
const INK_STROKE := preload("res://shaders/ink_stroke.gdshader")  # 붓 획 그어짐 (StrokeReveal, 12-16)
const SHOCKWAVE := preload("res://shaders/shockwave.gdshader")  # 맞는 순간 일렁임 (화면 읽기, 12-16)
const INK_SHADOW := preload("res://shaders/ink_shadow.gdshader")  # 순신 칼바람 그림자 (첫 떠남에 컴파일하지 않게, 12-23)
## 싸움 중에 처음 그려지던 것 (40 끊김): 광폭 기운 둘, 큰 적에 가린 영웅 윤곽, 회피 테두리, 여러 장 효과, 거인 기운.
const LATE := [preload("res://shaders/frenzy_rise.gdshader"), preload("res://shaders/frenzy_field.gdshader"), preload("res://shaders/hero_xray.gdshader"),
	preload("res://shaders/silhouette.gdshader"), preload("res://shaders/flipbook_ink.gdshader"), preload("res://shaders/aura_ramp.gdshader")]
## 거의 안 보이는 불투명도 (0이면 그리기에서 빠질 수 있다).
const ALPHA := 0.012

var textures: Array = []
## 이 판 영웅 (영웅별 먹 방울·별 부스러기 입자만 데운다, 세종 12-16).
var hero_id: String = ""
## 원정에서 불려 올 영웅들 (FxWarmup.run extra): 그 영웅 전용 셰이더도 데운다.
var extra_heroes: PackedStringArray = PackedStringArray()
## 기술 이름 (컷인 글씨).
var words: PackedStringArray = PackedStringArray()
## 그림 없이 그리는 효과의 셰이더 (FxWarmup.flow_shader): 대장이 처음 칠 때 컴파일하지 않게.
var flow: Array = []
## 미리 그릴 글자 [글꼴, 글, px, 테두리 px] (글꼴은 크기·테두리마다 글자판을 따로 만든다: 싸우는 중 처음 그리면 폰이 멈칫).
var texts: Array = []
## 몇 프레임 그리고 사라질지 (글이 많으면 글을 다 그릴 때까지 늘어난다).
var frames: int = 2
## 한 프레임에 처음 그리는 글자 수 상한: 글자판에 새로 그려 넣는 일이 판 시작 한 틀에 몰리지 않게
## (패 고르기 글자를 넣자 PC debug에서 한 틀 22~62ms, 끊김 12-08). 글자는 한 번 그리면 글꼴이 쥐고 있다.
const TEXT_CHARS_PER_FRAME := 32
## 재질 갈래를 한 프레임에 이만큼씩만 처음 그린다 (셰이더 첫 컴파일이 판 시작 한 틀에 몰리지 않게 — 폰은 한 틀에 여러 개를 컴파일하면 멈칫).
## 재질 줄(materials)의 앞쪽부터 물결(wave)로 나눈다: 물결 w는 틱 w+1부터 원래 프레임 수만큼 그리고 한 번 비운다. 그림·수치는 그대로.
const MATERIALS_PER_FRAME := 3
## 한 틀에 처음 그리는 그림 수: 전에는 모은 그림 전부를 재질마다 첫 틀에 그려 그리기가 1,200~2,700으로 뛰었다 (폴드 36 기록, 끊김 37).
## 그림 첫 올리기는 한 번이면 되니 재질 갈래는 본보기 그림 하나로만 그린다.
const TEXTURES_PER_FRAME := 12
## 한 틀에 처음 데울 flow 셰이더 수 (0 = 한꺼번에). FxWarmup.run은 1.
var flow_per_frame: int = 0
var textures_per_frame: int = TEXTURES_PER_FRAME
var chars_per_frame: int = TEXT_CHARS_PER_FRAME
var materials_per_frame: int = MATERIALS_PER_FRAME
## 참이면 이번 틀은 쉰다 (전장 목록에서 미리 데울 때: 손가락이 닿았거나 넘기는 중, HeroWarmAhead).
var rest := Callable()
## 데운 것을 WarmMarks에 적는다 (미리 데울 때만).
var mark := false
var _flow_i: int = 0
## 한 셰이더 묶음이 여러 겹이면(광개토 낙뢰, 사임당 나비 …) 겹을 감춰 두었다 한 틀에 하나씩 드러낸다. 그동안 그 노드는 시계를 멈춘다.
var _reveal: Array[CanvasItem] = []
var _held: Array[Node] = []
var _tex_i: int = 0
var _sample: Texture2D
var _left: int = 0
## 그림·재질 갈래를 그리는 프레임 수 (원래 frames): 그 뒤로는 글 묶음만 그린다 (그리기 호출이 판 시작 내내 늘지 않게).
var _full: int = 0
var _tick: int = 0
var _chunks: Array = []  # 프레임마다 그릴 글 [[글꼴, 글 조각, px, 테두리], ...]
var _chunk_i: int = 0
## 0보다 크면 글을 한 틀에 이 마이크로초만큼만 그린다 (S20: 글자 한 자를 글자판에 처음 그리는 데 ~0.6ms라 32자 묶음이 한 틀 17~20ms,
## 판 시작 1~2초에 40틀 몰려 50ms 넘는 틀 20여 개였다, 12-31). 글꼴·글·크기·테두리·그리는 글자는 그대로, 틀 사이 나누는 데만 쓴다. 0 = 예전(한 틀 한 묶음).
var text_budget_us: int = 0
## 시간 예산으로 그릴 글 조각 [글꼴, 글, px, 테두리] (조각 하나는 PIECE_CHARS자 안). _ready가 채운다.
var _pieces: Array = []
var _piece_i: int = 0
var _piece_seen: int = -1
var _piece_stall: int = 0
const PIECE_CHARS := 4
var _uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
var _cols := PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 1)])


func _ready() -> void:
	z_index = 100
	modulate = Color(1, 1, 1, ALPHA)
	var rows: Array = WarmMarks.fresh(_word_rows() + texts)
	_chunks = chunks(rows, chars_per_frame)
	if text_budget_us > 0:
		_pieces = WarmTextPieces.pieces(WarmTextPieces.digits_first(rows), PIECE_CHARS)
	_full = frames
	_sample = textures[0] if not textures.is_empty() else null
	textures = textures.filter(func(t: Variant) -> bool: return t is Texture2D and not WarmMarks.has(t))
	flow = flow.filter(func(sh: Shader) -> bool: return not WarmMarks.has(sh))
	var mats := materials(hero_id, extra_heroes).filter(func(m: Material) -> bool: return not (m is ShaderMaterial) or not WarmMarks.has((m as ShaderMaterial).shader, _kind(m)))
	frames = maxi(maxi(frames, _chunks.size() + 1), (mats.size() - 1) / materials_per_frame + _full + 2)
	frames = maxi(frames, ceili(textures.size() / float(textures_per_frame)) + 1)
	if flow_per_frame > 0:
		frames = maxi(frames, ceili(flow.size() / float(flow_per_frame)) + _full + 2)
	_left = frames
	var ie := ImpactExtras.data()  # 먹 튀김 입자: 입자 처리 셰이더 컴파일·첫 내뿜기 (12-16 '라')
	if ie.part_tex:
		for swing in [false, true]:
			InkBurstParticles.attach(self, InkBurstParticles.make(ie, swing, Vector2.RIGHT, Color(1, 1, 1, 1), 1.0, 1), global_position)
		var h: Variant = ie.heroes.get(hero_id)  # 이 판 영웅의 크기 먹 방울·별 부스러기 (세종 12-16): 재질이 따로라 따로 데운다
		if h is Dictionary and (h.has("dot_k") or h.has("fleck_color")):
			InkBurstParticles.attach(self, InkBurstParticles.make(ie, false, Vector2.RIGHT, Color.WHITE, float(h.get("dot_k", 1.0)), 1), global_position)
			if h.has("fleck_color") and ie.fleck_tex:
				InkBurstParticles.attach(self, InkBurstParticles.make(ie, false, Vector2.RIGHT, Color.WHITE, 1.0, 1, ie.fleck_tex), global_position)
		if h is Dictionary and h.has("petal_color") and ie.petal_tex:  # 꽃잎 튀김 (사임당 12-16): 그림 첫 사용만, 이 판 영웅이 쓸 때
			InkBurstParticles.attach(self, InkBurstParticles.make(ie, false, Vector2.RIGHT, Color.WHITE, 1.0, 1, ie.petal_tex), global_position)
	for mi in mats.size():
		var mat: Material = mats[mi]
		var n := Node2D.new()
		n.material = mat
		if mat != null:
			n.set_meta(&"wave", mi / materials_per_frame)  # 글 갈래(재질 없음, 맨 앞)는 처음부터 끝까지
		n.draw.connect(_draw_set.bind(n))
		add_child(n)
	if flow_per_frame <= 0:
		_add_flows(flow.size())


## 다음 n개의 flow 셰이더를 데우기 시작한다.
func _add_flows(n: int) -> void:
	while n > 0 and _flow_i < flow.size():
		var from := get_child_count()
		_add_flow(flow[_flow_i] as Shader)
		if flow_per_frame > 0:
			_hold_pieces(from)
		_flow_i += 1
		n -= 1


func _hold_pieces(from: int) -> void:
	for i in range(from, get_child_count()):
		var top := get_child(i)
		var parts: Array = top.find_children("*", "CanvasItem", true, false)
		parts.push_front(top)
		for p: Node in parts:
			if p is CanvasItem and (p as CanvasItem).visible and ((p as CanvasItem).material != null or p is MultiMeshInstance2D or p is MeshInstance2D):
				_reveal.append(p as CanvasItem)
				(p as CanvasItem).visible = false
		top.process_mode = Node.PROCESS_MODE_DISABLED
		_held.append(top)
	_show_piece()


func _show_piece() -> void:
	if not _reveal.is_empty():
		var p: Variant = _reveal.pop_front()
		if is_instance_valid(p):
			(p as CanvasItem).visible = true
			if (p as Node).has_meta(&"from"):
				(p as Node).set_meta(&"from", _tick)  # 드러난 틀부터 센다 (_draw_flow)
	if _reveal.is_empty():
		for h: Variant in _held:
			if is_instance_valid(h):
				(h as Node).process_mode = Node.PROCESS_MODE_INHERIT
		_held.clear()


func _add_flow(sh: Shader) -> void:
	if sh == SjBand.SHADER:  # MultiMesh 길
		SjBrushMesh.warm(self)  # 정음진 변형의 큰 붓 획 (32)
		var look: SjLetterData = load("res://data/vfx/sj_letters.tres")
		for row in look.warm_rows:
			SjBand.make(self, look, row, 1.0, 0.0, 0.1, 1.0).show_at(PackedVector2Array([Vector2.ZERO]), PackedFloat32Array(), 1.0, -1.0, 9.0)  # 세기 1.0: 옅음은 이 층의 0.012만 (0.02를 또 곱하면 0.007 아래라 안 그려진다). 자리를 안 주면(show_at) 크기 0이라 안 그려진다
		return
	if sh == GwStorm.BOLT:  # 여러 개를 한 번에 그리는 길(MultiMesh)이라 네모로는 안 데워진다
		GwStorm.warm(self)
		return
	if sh == ChainLinks.SHADER:
		ChainLinks.warm(self)
		return
	if sh == BossHitFx.JET:
		BossHitFx.warm(self)
		return
	if sh == AxeSplitFx.SHADER:  # 진짜 노드 그대로 (돌·금까지 같은 길)
		add_child(AxeSplitFx.make(AxeSplitData.new(), Vector2.ZERO, Vector2.RIGHT, 1.5, false))
		return
	if sh == PowderJarFx.JAR:
		PowderJarFx.warm(self)
		return
	if sh == FireScar.SHADER:
		FireScar.warm(self)
		return
	if sh == SnowWake.SNOW:
		SnowWake.warm(self)
		return
	if sh == SoilWake.SHADER:
		SoilWake.warm(self)  # 말발굽 먼지와 셰이더는 같고 그리는 길이 다르다: 아래 것과 함께
	if StrikeField.warm_shader(self, sh) or VenomTuftArt.warm(self, sh):
		return
	if sh == SaButterflyFx.WING:
		SaButterflyFx.warm(self)
		return
	if OutburstFx.warm(self, sh):  # 벌떼·댓잎 (33): 이것도 MultiMesh 길
		return
	var n := Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	n.material = m
	n.set_meta(&"from", _tick)
	n.draw.connect(_draw_flow.bind(n))
	add_child(n)


## 효과가 쓰는 재질 갈래: 그냥(null), 더하기 빛, 수묵 자국(ink_decal), 기술 입자(ink_vfx), 적 테두리.
static func materials(hero: String = "", extra: PackedStringArray = PackedStringArray()) -> Array:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var flat := CanvasItemMaterial.new()  # 반 해상도 연기 (PowderSmoke)
	flat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	var out: Array = [null, add, flat]
	for sh in [INK_DECAL, INK_VFX, ENEMY_RIM, ENEMY_LIVE, DeepSealFx.LIVE_SOIL, ConquerorSealFx.SHADER, INK_STROKE, SHOCKWAVE, INK_SHADOW, YiBowStroke.WAVE, TellOwnBody.SHADER, ScrollBloomFx.BLOOM, SaInkPathFx.GROW] + LATE:
		if not _hero_uses(sh, hero) and not _any_uses(sh, extra):
			continue
		var m := ShaderMaterial.new()
		m.shader = sh
		out.append(m)
	var reveal := ShaderMaterial.new()  # 그림 조각 칠함 층 (reveal_mode 갈래)
	reveal.shader = INK_DECAL
	reveal.set_shader_parameter("reveal_mode", true)
	out.append(reveal)
	return out


## 영웅 전용 셰이더는 그 영웅 판에서만 데운다 (32 시작 멈칫: 안 쓰는 셰이더 넷까지 첫 틀에 컴파일하던 것). 영웅 이름이 없으면(시험) 모두.
static func _any_uses(sh: Shader, heroes: PackedStringArray) -> bool:
	for h in heroes:
		if _hero_uses(sh, h):
			return true
	return false


static func _hero_uses(sh: Shader, hero: String) -> bool:
	if hero == "":
		return true
	if sh == DeepSealFx.LIVE_SOIL or sh == ConquerorSealFx.SHADER:
		return hero == "gwanggaeto"
	if sh == ScrollBloomFx.BLOOM or sh == SaInkPathFx.GROW:
		return hero == "shin_saimdang"
	if sh == YiBowStroke.WAVE:
		return hero == "yi_sun_sin"
	return true


func _process(_delta: float) -> void:
	var vp := get_viewport()
	if vp is SubViewport:  # 숨은 예열 화면 (FxWarmup.run): 가운데에 둔다
		position = Vector2(vp.size) * 0.5
	else:
		var cam := vp.get_camera_2d()
		global_position = cam.get_screen_center_position() if cam else Vector2.ZERO
	if _left <= 0:
		(get_parent() if vp is SubViewport else self).queue_free()  # 숨은 화면째 지운다
		return
	if rest.is_valid() and rest.call():
		return
	_left -= 1
	_tick += 1
	if _reveal.is_empty():
		if mark and _flow_i > 0:  # 앞 틀까지 드러낸 것은 한 번 그려졌다
			WarmMarks.add(flow[_flow_i - 1] as Shader)
		_add_flows(flow_per_frame)
	else:
		_show_piece()
	if not _reveal.is_empty() or (flow_per_frame > 0 and _flow_i < flow.size()):
		_left = maxi(_left, _full + 2)  # 겹이 남았으면 다 그릴 때까지 산다
	if _piece_i != _piece_seen:
		_piece_seen = _piece_i
		_piece_stall = 0
	elif _piece_i < _pieces.size():
		_piece_stall += 1
	if _piece_i < _pieces.size() and (_piece_stall < 5 or DisplayServer.get_name() != "headless"):
		_left = maxi(_left, 2)  # 글 조각이 남았으면 다 그릴 때까지 산다 (시간 예산이라 몇 틀 걸릴지 모른다). 그리기가 없는 헤드리스에서만 5틀 내내 못 그리면 놓는다 — 폰에서는 조각을 놓지 않는다
	for c in get_children():  # 재질 갈래는 자기 물결부터 원래 프레임 수 + 한 번(비우기)만, 글 갈래(null)는 끝까지
		if (c as CanvasItem).material == null or c.has_meta(&"from") or (_tick > _wave(c) and _tick <= _wave(c) + _full + 1):
			(c as CanvasItem).queue_redraw()


func _wave(n: Node) -> int:
	return int(n.get_meta(&"wave", 0))


func _draw_set(n: Node2D) -> void:
	if _tick <= 0:  # 첫 틀 앞의 그리기 요청
		return
	if n.material == null:  # 글 갈래: 그림도 여기서 한 틀 몇 장씩 처음 그린다
		_draw_textures(n)
		if _tick <= _full:
			_draw_shapes(n)
		_draw_text_chunk(n)
		return
	if _tick <= _wave(n) or _tick - _wave(n) > _full:  # 아직 이 재질의 차례가 아니거나 끝남 (빈 그리기로 비운다)
		return
	if _sample != null:
		_draw_tex(n, _sample, 0)
	_draw_shapes(n)
	if mark and n.material is ShaderMaterial:
		WarmMarks.add((n.material as ShaderMaterial).shader, _kind(n.material))


## 같은 셰이더의 다른 갈래 이름 (칠함 층).
static func _kind(m: Material) -> String:
	return "reveal" if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("reveal_mode") == true else "mat"


func _draw_textures(n: Node2D) -> void:
	for k in textures_per_frame:
		if _tex_i >= textures.size():
			return
		_draw_tex(n, textures[_tex_i] as Texture2D, _tex_i)
		if mark:
			WarmMarks.add(textures[_tex_i] as Texture2D)
		_tex_i += 1


## 네모와 여러모꼴 두 갈래로 (화면 가운데 ±48 안).
func _draw_tex(n: Node2D, tex: Texture2D, i: int) -> void:
	var p := Vector2((i % 16) * 6.0, (i / 16 % 16) * 6.0) - Vector2(48, 48)
	n.draw_texture_rect(tex, Rect2(p, Vector2(4, 4)), false)
	n.draw_polygon(PackedVector2Array([p, p + Vector2(4, 0), p + Vector2(4, 4), p + Vector2(0, 4)]), _cols, _uv, tex)


func _draw_shapes(n: Node2D) -> void:
	n.draw_line(Vector2(-8, 0), Vector2(8, 0), Color.WHITE, 2.0)
	n.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(0, 4)]), Color.WHITE)
	n.draw_circle(Vector2.ZERO, 3.0, Color.WHITE)


## 기술 이름 (컷인 글씨): 컷인과 같은 크기·테두리로 (SkillCutin.draw_name). 다른 글과 함께 나눠 그린다.
func _word_rows() -> Array:
	if words.is_empty():
		return []
	var st := SkillStageFeel.get_default()
	var px := st.cutin_font_px if st else 84
	return [[UiStyle.TITLE_FONT, "".join(words), px, maxi(px / 10, 4)]]


## 그물(세모 묶음)과 네모 두 갈래만 — 그림은 다른 재질이 데운다.
func _draw_flow(n: Node2D) -> void:
	if _tick - int(n.get_meta(&"from", 0)) <= _full:
		n.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)]), _cols, _uv)
		n.draw_rect(Rect2(6, 0, 4, 4), Color.WHITE)


## 글은 프레임마다 한 묶음씩 (앞 묶음은 이미 글자판에), 글 갈래(재질 없음)만.
func _draw_text_chunk(n: Node2D) -> void:
	if text_budget_us > 0:
		_draw_text_budget(n)
		return
	if n.material == null and _chunk_i < _chunks.size():
		for t: Array in _chunks[_chunk_i]:
			if int(t[2]) <= 0:  # 크기 0 글은 그리지 않는다 (글꼴 엔진 오류 줄, 12-17)
				continue
			UiStyle.text(n, t[0], Vector2(-40, 0), t[1], t[2], Color.WHITE, -1.0, Color.BLACK, t[3])
			if mark:
				WarmMarks.add_text(t[0], t[1], t[2], t[3])
		_chunk_i += 1


## 글 목록을 프레임마다 글자 수 per 이하 묶음으로 나눈다 (긴 글은 조각내도 된다: 글자판은 글자마다).
static func chunks(list: Array, per: int) -> Array:
	per = maxi(per, 1)
	var out: Array = []
	var cur: Array = []
	var room := per
	for t: Array in list:
		var s := String(t[1])
		while s != "":
			if room <= 0:
				out.append(cur)
				cur = []
				room = per
			var piece := s.left(room)
			s = s.substr(piece.length())
			cur.append([t[0], piece, t[2], t[3]])
			room -= piece.length()
	if not cur.is_empty():
		out.append(cur)
	return out


## 시간 예산으로: 글 조각을 하나씩 그리며 text_budget_us가 지나면 멈추고 남은 것은 다음 틀로 (한 틀에 적어도 한 조각).
func _draw_text_budget(n: Node2D) -> void:
	if n.material != null or _piece_i >= _pieces.size():
		return
	var t0 := Time.get_ticks_usec()
	while _piece_i < _pieces.size():
		var t: Array = _pieces[_piece_i]
		_piece_i += 1
		if int(t[2]) > 0:  # 크기 0 글은 그리지 않는다 (글꼴 엔진 오류 줄, 12-17)
			UiStyle.text(n, t[0], Vector2(-40, 0), t[1], t[2], Color.WHITE, -1.0, Color.BLACK, t[3])
			if mark:
				WarmMarks.add_text(t[0], t[1], t[2], t[3])
		if Time.get_ticks_usec() - t0 >= text_budget_us:
			break

