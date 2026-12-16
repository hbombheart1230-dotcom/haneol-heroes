class_name StrokeReveal
extends RefCounted
## 붓 획 그어짐 (12-16 사용자 고름 '가', data/vfx/stroke_reveal.tres): 기술 그림이 붓으로 칠해지고(draw_on) → 머물고 → 마르며 갉아진다(erode).
## 두 길: (1) 제 노드로 그리는 기술 그림 (부채 파도 마루·먹 용·물길) — 노드에 ink_stroke 셰이더를 씌우고 나이를 넘긴다 (노드마다 재질 하나,
## 노드가 이미 제 그리기 묶음이라 그리기 호출은 늘지 않는다). (2) 그림 조각 (VfxDecals) — heroes 영웅의 SkillVfxData를 판 시작에 모아 두고(register),
## 그 조각은 나온 뒤 draw_on 동안만 칠함 층에서 그린다 (VfxDecals, 셰이더 ink_decal의 reveal_mode).

const SHADER := preload("res://shaders/ink_stroke.gdshader")
const PATH := "res://data/vfx/stroke_reveal.tres"

## 측정 도구가 끌 수 있다 (전/후 비교, tools/shots/stroke_blade_board.gd).
static var enabled: bool = true
static var _data: StrokeRevealData
## 그어짐을 쓰는 그림 조각 (SkillVfxData 인스턴스 id → true).
static var _vfx: Dictionary = {}


static func data() -> StrokeRevealData:
	if _data == null:
		_data = load(PATH) as StrokeRevealData
		if _data == null:
			_data = StrokeRevealData.new()
	return _data


## heroes 영웅이면 그 영웅 자원 그래프의 그림 조각 설정을 모은다 (판 시작 한 번, FxWarmup.collect — 순수 계산).
static func register(hero: HeroData) -> void:
	if hero == null or not data().heroes.has(String(hero.id)):
		return
	for v in FxWarmup.collect([hero])["vfx"]:
		_vfx[(v as Resource).get_instance_id()] = true


## 그어짐을 쓰는 그림 조각인가 (커지며 나타나기 대신 칠해진다).
static func owns(d: SkillVfxData) -> bool:
	return enabled and d != null and _vfx.has(d.get_instance_id())


## 이 그림 조각을 칠함 층에서 그리는가 (나온 지 t초).
static func wants(d: SkillVfxData, t: float) -> bool:
	return t < data().draw_on and owns(d)


## 칠함 층 재질 (그림 조각 재질을 복사해 reveal_mode를 켠다).
static func decal_material(base: ShaderMaterial) -> ShaderMaterial:
	var d := data()
	var m := base.duplicate() as ShaderMaterial
	m.set_shader_parameter("reveal_mode", true)
	m.set_shader_parameter("reveal_soft", d.decal_soft)
	m.set_shader_parameter("reveal_jitter", d.decal_jitter)
	m.set_shader_parameter("reveal_front_ink", d.decal_front_ink)
	m.set_shader_parameter("reveal_life", d.decal_life)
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
static func update(node: CanvasItem, t: float, life: float) -> void:
	var m := node.material as ShaderMaterial if node else null
	if m == null or m.shader != SHADER:
		return
	var d := data()
	m.set_shader_parameter("reveal", progress(t, d.draw_on))
	var dry_from := life * (1.0 - d.erode_share)
	m.set_shader_parameter("erode", clampf((t - dry_from) / maxf(life - dry_from, 0.001), 0.0, 1.0))


## 칠함 진행 (빨리 그어지고 끝에서 느려진다).
static func progress(t: float, draw_on: float) -> float:
	var k := clampf(t / maxf(draw_on, 0.001), 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 2.0)
