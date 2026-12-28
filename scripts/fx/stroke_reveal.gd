class_name StrokeReveal
extends RefCounted
## 붓 획 그어짐 (12-16 사용자 고름 '가', data/vfx/stroke_reveal.tres): 기술 그림이 붓으로 칠해지고(draw_on) → 머물고 → 마르며 갉아진다(erode).
## 두 길: (1) 제 노드로 그리는 기술 그림 (부채 파도 마루·먹 용·물길) — 노드에 ink_stroke 셰이더를 씌우고 나이를 넘긴다 (노드마다 재질 하나,
## 노드가 이미 제 그리기 묶음이라 그리기 호출은 늘지 않는다). (2) 그림 조각 (VfxDecals) — heroes 영웅의 SkillVfxData를 판 시작에 모아 두고(register),
## 그 조각은 나온 뒤 draw_on 동안만 칠함 층에서 그린다 (VfxDecals, 셰이더 ink_decal의 reveal_mode).

const SHADER := preload("res://shaders/ink_stroke.gdshader")
const PATH := "res://data/vfx/stroke_reveal.tres"
## 순신 '사임당식' (YiFinisherFrame): 순신 그림 조각이 사임당 칠함 값(paint 이 열쇠)으로 칠해진다.
const YI_BRUSH := "yi_sun_sin_brush"

## 측정 도구가 끌 수 있다 (전/후 비교, tools/shots/stroke_blade_board.gd).
static var enabled: bool = true
static var _data: StrokeRevealData
## 그어짐을 쓰는 그림 조각 (SkillVfxData 인스턴스 id → 영웅 id).
static var _vfx: Dictionary = {}
## 이번 판 영웅의 화가 차례 (StrokeRevealData.paint[영웅], 없으면 빈 사전 = 예전 그대로). register가 판마다 다시 정한다.
static var _paint: Dictionary = {}
## 판 중에 들인 그림 조각 (대장 원소 붓, BossBrush.adopt): 판이 바뀌면 (register) 내보낸다 — 스위치가 꺼진 판에 남지 않게.
static var _adopted: Array[int] = []


static func data() -> StrokeRevealData:
	if _data == null:
		_data = load(PATH) as StrokeRevealData
		if _data == null:
			_data = StrokeRevealData.new()
	return _data


## heroes 영웅이면 그 영웅 자원 그래프의 그림 조각 설정을 모은다 (판 시작 한 번, FxWarmup.collect — 순수 계산).
static func register(hero: HeroData) -> void:
	_paint = {}
	for id in _adopted:
		_vfx.erase(id)
	_adopted.clear()
	if hero == null or not data().heroes.has(String(hero.id)):
		return
	var id := String(hero.id)
	if id == "yi_sun_sin" and YiFinisherFrame.get_default().is_brush() and data().paint.has(YI_BRUSH):
		id = YI_BRUSH  # 사임당식: 사임당 칠함 (0.24초·칠 차례 0.6·조각 0.34초)
	var p: Variant = data().paint.get(id)
	_paint = p if p is Dictionary else {}
	for v in FxWarmup.collect([hero])["vfx"]:
		_vfx[(v as Resource).get_instance_id()] = id


## 그림 조각 d를 key의 칠함 값으로 들인다 (판 중에, 대장 원소 붓 12-20). 다음 판 register가 내보낸다.
static func adopt(d: SkillVfxData, key: String) -> void:
	if d == null or _vfx.has(d.get_instance_id()):
		return
	_vfx[d.get_instance_id()] = key
	_adopted.append(d.get_instance_id())


## 들인 그림 하나를 다시 내보낸다 (잠깐 들인 것, StrikeLead).
static func release(d: SkillVfxData) -> void:
	var i := _adopted.find(d.get_instance_id()) if d else -1
	if i >= 0:
		_adopted.remove_at(i)
		_vfx.erase(d.get_instance_id())


## 이미 놓인 그림 조각의 번호를 버린다 (적장 사냥: 한 판에 대장이 수십 번 바뀌어 목록이 계속 길어졌다). 살아 있는 것은 그대로.
static func prune() -> void:
	for i in range(_adopted.size() - 1, -1, -1):
		if not is_instance_id_valid(_adopted[i]):
			_vfx.erase(_adopted[i])
			_adopted.remove_at(i)


## d를 칠하는 열쇠의 칠함 값 (없으면 빈 사전).
static func paint_of(d: SkillVfxData) -> Dictionary:
	var p: Variant = data().paint.get(hero_of(d)) if d else null
	return p if p is Dictionary else {}


## 이 그림 조각을 칠하는 영웅 열쇠 (없으면 "").
static func hero_of(d: SkillVfxData) -> String:
	return String(_vfx.get(d.get_instance_id(), "")) if d else ""


## 이 그림 조각을 칠하는 시간 (영웅 차례가 있으면 그 값).
static func draw_on_of(d: SkillVfxData) -> float:
	var p: Variant = data().paint.get(_vfx.get(d.get_instance_id(), "")) if d else null
	return float((p as Dictionary).get("draw_on", data().draw_on)) if p is Dictionary else data().draw_on


## 그림 조각 d가 나온 지 t초에 칠해진 몫 (on초에 다). paint의 "lead"가 있으면 첫 칸부터 그만큼 칠해져 나온다
## (대장·정예 원소 붓, 메인 12-27 '치는 순간이 가장 세야 한다'). 없으면 예전 그대로 0부터.
static func painted(d: SkillVfxData, t: float, on: float) -> float:
	return lerpf(clampf(float(paint_of(d).get("lead", 0.0)), 0.0, 1.0), 1.0, progress(t, on))


## 이번 판 차례 세기 (셰이더 reveal_paint / paint). 0 = 모두 함께.
static func paint_rank() -> float:
	return float(_paint.get("rank", 0.0)) if enabled else 0.0


## 조각 묶음을 칠하는 시간 (VfxPieces: 두루마리는 scroll_on, 부채꼴 조각은 pieces_on; 0 = 예전 그대로).
static func pieces_on(d: SkillVfxData) -> float:
	if not owns(d):
		return 0.0
	var key := "scroll_on" if d.piece_mode == SkillVfxData.PieceMode.SCROLL else "pieces_on"
	var p := paint_of(d) if _adopted.has(d.get_instance_id()) else _paint  # 들인 그림(대장 원소 붓)은 제 값, 영웅 그림은 이번 판 영웅 값
	return float(p.get(key, 0.0))


## 풀벌레 그려지기 차례 세기 (0 = 예전 위에서 아래로 자르기).
static func critter_rank() -> float:
	return float(_paint.get("critter_rank", 0.0)) if enabled else 0.0


## 그어짐을 쓰는 그림 조각인가 (커지며 나타나기 대신 칠해진다).
static func owns(d: SkillVfxData) -> bool:
	return enabled and d != null and _vfx.has(d.get_instance_id())


## 이 그림 조각을 칠함 층에서 그리는가 (나온 지 t초).
static func wants(d: SkillVfxData, t: float) -> bool:
	return owns(d) and t < draw_on_of(d)


## 칠함 층 재질 (그림 조각 재질을 복사해 reveal_mode를 켠다).
static func decal_material(base: ShaderMaterial) -> ShaderMaterial:
	var d := data()
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("reveal_mode", true)
	m.set_shader_parameter("reveal_soft", d.decal_soft)
	m.set_shader_parameter("reveal_jitter", d.decal_jitter)
	m.set_shader_parameter("reveal_front_ink", d.decal_front_ink)
	m.set_shader_parameter("reveal_life", d.decal_life)
	m.set_shader_parameter("reveal_paint", paint_rank())
	return m


## 칠함 재질의 차례 세기를 이번 판 영웅에 맞춘다 (판마다 영웅이 바뀌어도 재질 하나, 값이 같으면 그대로).
## rank ≥ 0이면 그 세기 (적 효과 층: 대장 원소 붓 차례, BossBrush).
static func sync_paint(m: ShaderMaterial, rank: float = -1.0) -> void:
	var r := rank if rank >= 0.0 and enabled else paint_rank()
	if m and float(m.get_shader_parameter("reveal_paint")) != r:
		m.set_shader_parameter("reveal_paint", r)


## 풀벌레 칠함 재질 (위에서 아래로, 먹 윤곽 먼저 색 나중): 그려지는 동안만 그림 노드에 (SummonCritter).
static func critter_material() -> ShaderMaterial:
	var d := data()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("axis", Vector2.DOWN)
	m.set_shader_parameter("soft", d.soft)
	m.set_shader_parameter("jitter", d.jitter)
	m.set_shader_parameter("front_ink", d.front_ink)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("noise_uv", d.noise_uv)
	m.set_shader_parameter("paint", critter_rank())
	m.set_shader_parameter("reveal", 0.0)
	return m


## node에 재질을 씌운다. axis: 획 방향(UV), tail_dry: 꼬리 먼저 마름.
static func attach(node: CanvasItem, axis: Vector2 = Vector2.RIGHT, tail_dry: float = 0.0) -> void:
	if not enabled or node == null:
		return
	var d := data()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("axis", axis)
	m.set_shader_parameter("soft", d.soft)
	m.set_shader_parameter("jitter", d.jitter)
	m.set_shader_parameter("front_ink", d.front_ink)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("noise_uv", d.noise_uv)
	m.set_shader_parameter("tail_dry", tail_dry)
	m.set_shader_parameter("erode_gain", d.erode_gain)
	node.material = m
	update(node, 0.0, 1.0)


## t: 노드 나이(초), life: 노드 전체 수명(초). 마름은 수명 끝 erode_share 몫 동안.
static func update(node: CanvasItem, t: float, life: float, draw_on := -1.0) -> void:
	var m := node.material as ShaderMaterial if node else null
	if m == null or m.shader != SHADER:
		return
	var d := data()
	m.set_shader_parameter("reveal", progress(t, d.draw_on if draw_on < 0.0 else draw_on))
	var dry_from := life * (1.0 - d.erode_share)
	m.set_shader_parameter("erode", clampf((t - dry_from) / maxf(life - dry_from, 0.001), 0.0, 1.0))


## 칠함 진행 (빨리 그어지고 끝에서 느려진다).
static func progress(t: float, draw_on: float) -> float:
	return ease_out(clampf(t / maxf(draw_on, 0.001), 0.0, 1.0))


## 칠함 곡선 (k 0~1 → 빨리 오르고 끝에서 느려짐): 부채 파도·아군 칠함·그림 띠가 같이 쓴다.
static func ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 2.0)


## 다 칠해진 뒤 마름만: since = 마르기 시작한 뒤 초 (음수면 아직), dry = 마르는 시간 (지진 갈라짐 등).
static func dry(node: CanvasItem, since: float, dry_time: float) -> void:
	var m := node.material as ShaderMaterial if node else null
	if m == null:
		return
	m.set_shader_parameter("reveal", 1.0)
	m.set_shader_parameter("erode", clampf(since / maxf(dry_time, 0.001), 0.0, 1.0))
