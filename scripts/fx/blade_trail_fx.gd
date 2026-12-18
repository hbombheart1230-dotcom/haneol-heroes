class_name BladeTrailFx
extends Node2D
## 칼끝 먹 띠 (12-16 사용자 고름 '나', data/vfx/blade_trail.tres): 실시간 3D 영웅의 손뼈 + 칼끝 몫을 매 프레임
## 3D 화면(SubViewport) → 몸 그림(AnimatedSprite2D) → 세계 자리로 옮겨, 실제 휘두른 호를 따라 가늘어지는 붓 띠를 그린다.
## 칼날 쪽(칼끝 ~ 칼 길이 blade_share 안쪽)을 띠로 쓸어 칼이 지나간 면이 보인다. 그리기 호출 1 (삼각형 띠 한 장).
## 영웅 그림 바로 뒤에 그리는 자식 (같은 y 정렬): 영웅 앞(아래쪽)에 선 적은 띠를 덮고, 뒤의 적 위로는 칼 반경 안만 — 적을 덮지 않는다.
## 점은 세계 자리로 모으고 그릴 때 이 노드 자리로 옮긴다. heroes에 없는 영웅에는 붙지 않는다 (영웅이 늘면 칼끝만 적는다).

const PATH := "res://data/vfx/blade_trail.tres"
const INK_SHADER := preload("res://shaders/ink_vfx.gdshader")
## 새 판 띠 재질: 붓 획 셰이더 (흰 물마루 가장자리 그라디언트·끊어 치기·선 떨림·마르며 사라짐, 12-17).
const STROKE_SHADER := preload("res://shaders/ink_stroke.gdshader")

## 측정 도구가 끌 수 있다 (전/후 비교).
static var enabled: bool = true

var data: BladeTrailData
var rig: Node
var sprite: AnimatedSprite2D
var _bone: int = -1
var _skel: Skeleton3D
var _tip := Vector3.ZERO
## 슬롯 이름 → 쓴 뒤 띠를 그리는 시간(초) (SkillCaster.skill_cast로 켠다).
var _slots: Dictionary = {}
var _left: float = 0.0
## {tip: Vector2, base: Vector2, t: float}
var _pts: Array[Dictionary] = []
var _clock: float = 0.0
## 띠 색 (영웅마다 heroes[id].color, 없으면 data.color).
var color := Color.WHITE
## 띠 가장자리 먹 색 (heroes[id].edge, 없으면 셰이더 기본 먹): 순신은 파도 색띠의 짙은 쪽.
var edge := Color(0.09, 0.09, 0.11, 1.0)
## 가는 바깥 먹 테두리 세기 (heroes[id].rim_ink, 0 = 없음): 광개토 노랑 속·주황 가장자리 바깥.
var rim_ink: float = 0.0
## 띠 폭 몫·점 수명 (영웅마다 heroes[id].blade_share·life, 없으면 data 값): 긴 창은 좁게.
var share: float = 0.35
var life: float = 0.22
## 새 판 (heroes[id].fresh, 12-17 순신 '파도물결'): 띠 안쪽(손 쪽) → 바깥(칼끝) 색 사이와 흰 물마루·물보라 자식. gate가 끄면 지금 판.
var fresh_gate: FxLookGate
var inner := Color.WHITE
var outer := Color.WHITE
var crest: BladeCrestFx
## 새 판 재질·셰이더 값 (heroes[id].fresh.stroke: 셰이더 uniform 이름 → 값). 지금 판 재질은 _ink_mat.
var _stroke_mat: ShaderMaterial
var _ink_mat: ShaderMaterial
var _stroke: Dictionary = {}
## 새 판 폭 넘침: 새 점이 이만큼 더 넓게 나왔다가 돌아온다 (0 = 없음, 오버슈트).
var overshoot: float = 0.0
## 새 판에서만 평타 휘두를 때 띠를 그리는 초 (heroes[id].fresh.basic, 0 = 없음).
var fresh_basic: float = 0.0


static func load_data() -> BladeTrailData:
	return load(PATH) as BladeTrailData if ResourceLoader.exists(PATH) else null


## 켜져 있고 이 영웅 칼끝이 적혀 있으면 view 밑에 붙인다.
static func attach(view: Node, p_rig: Node, p_sprite: AnimatedSprite2D, hero_id: StringName) -> BladeTrailFx:
	var d := load_data()
	if not enabled or d == null or p_rig == null or not d.heroes.has(String(hero_id)):
		return null
	var fx := BladeTrailFx.new()
	fx.data = d
	fx.rig = p_rig
	fx.sprite = p_sprite
	var h: Dictionary = d.heroes[String(hero_id)]
	fx._tip = h.get("tip", Vector3.ZERO)
	fx._slots = h.get("slots", {})
	fx.color = h.get("color", d.color)
	fx.edge = h.get("edge", fx.edge)
	fx.rim_ink = float(h.get("rim_ink", 0.0))
	fx.share = float(h.get("blade_share", d.blade_share))
	fx.life = float(h.get("life", d.life))
	fx.set_meta(&"bone_name", String(h.get("bone", "RightHand")))
	fx._fresh(h.get("fresh", {}))
	fx.name = "BladeTrailFx"
	view.add_child(fx)
	var pl := MetaRef.valid(view.get("player")) as Node  # 풀린 객체 as 금지 (출시 엔진 SIGSEGV)
	var caster := pl.get_node_or_null("SkillCaster") if pl else null
	if caster:
		caster.skill_cast.connect(fx._on_cast)
	var aa := pl.get_node_or_null("AutoAttack") if pl else null  # "BASIC": 평타 휘두를 때도 (사임당 붓끝, 12-16)
	if aa and (fx._slots.has("BASIC") or fx.fresh_basic > 0.0) and aa.has_signal(&"melee_windup"):
		aa.connect(&"melee_windup", fx._on_basic)
	return fx


## 새 판 설정 (비면 없음): 띠 색 사이 + 흰 물마루 자식.
func _fresh(f: Dictionary) -> void:
	if f.is_empty():
		return
	fresh_gate = load(String(f.get("gate", ""))) as FxLookGate if ResourceLoader.exists(String(f.get("gate", ""))) else null
	fresh_basic = float(f.get("basic", 0.0))
	overshoot = float(f.get("overshoot", 0.0))
	_stroke = f.get("stroke", {})
	inner = f.get("inner", color)
	outer = f.get("outer", color)
	var c := BladeCrestFx.new()
	c.name = "BladeCrestFx"
	c.trail = self
	c.gate = fresh_gate
	c.spray_tex = load(String(f["spray_tex"])) as Texture2D if f.has("spray_tex") else null
	c.glint_tex = data.tex if data else null
	c.glint_px = float(f.get("glint_px", 0.0))
	c.glint_color = f.get("glint_color", c.glint_color)
	c.crest_color = f.get("crest_color", c.crest_color)
	c.spray_px = float(f.get("spray_px", c.spray_px))
	c.spray_every = int(f.get("spray_every", c.spray_every))
	c.spray_uv = f.get("spray_uv", c.spray_uv)
	crest = c
	add_child(c)


func fresh_on() -> bool:
	return crest != null and (fresh_gate == null or fresh_gate.fresh)


func _on_basic(_dir: Vector2) -> void:
	var secs := float(_slots.get("BASIC", 0.0))
	if fresh_on():  # 새 판: 평타 휘두름에도 물마루 띠 (12-17 '기본 탭부터')
		secs = maxf(secs, fresh_basic)
	_left = maxf(_left, secs)


func _on_cast(slot: int, _hits: int) -> void:
	var key: String = SkillCaster.Slot.keys()[slot]
	if _slots.has(key):
		_left = float(_slots[key])


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = INK_SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("roughness", data.roughness)
	m.set_shader_parameter("edge_ink", data.edge_ink)
	m.set_shader_parameter("ink", edge)
	m.set_shader_parameter("rim_ink", rim_ink)
	_ink_mat = m
	material = m
	if not _stroke.is_empty():
		_stroke_mat = ShaderMaterial.new()
		_stroke_mat.shader = STROKE_SHADER
		_stroke_mat.set_shader_parameter("noise_tex", InkNoise.texture())
		_stroke_mat.set_shader_parameter("ink", edge)
		for k: String in _stroke:
			_stroke_mat.set_shader_parameter(k, _stroke[k])


func _process(delta: float) -> void:
	_clock += delta
	if _stroke_mat:
		material = _stroke_mat if fresh_on() else _ink_mat
	while not _pts.is_empty() and _clock - float(_pts[0]["t"]) > life:
		var gone: Dictionary = _pts.pop_front()
		if crest:
			crest.drop(gone)
	if _left > 0.0:
		_left -= delta
		_sample()
	VfxDecals.redraw_if(self, _pts.size() >= 2)  # 띠가 없으면 다시 그리지 않는다 (끊김 12-18)


func _sample() -> void:
	if not is_instance_valid(rig) or not is_instance_valid(sprite):
		return
	if not is_instance_valid(_skel):
		var pivot := MetaRef.valid(rig.get("pivot")) as Node
		if pivot == null:
			return
		var found: Array = pivot.find_children("*", "Skeleton3D", true, false)
		if found.is_empty():
			return
		_skel = found[0]
		_bone = _skel.find_bone(String(get_meta(&"bone_name")))
	if _bone < 0:
		return
	var hand := _skel.global_transform * _skel.get_bone_global_pose(_bone)
	var tip := _to_world(hand * _tip)
	var base := _to_world(hand * (_tip * (1.0 - share)))
	if not _pts.is_empty() and (_pts[-1]["tip"] as Vector2).distance_to(tip) < data.min_step:
		return
	_pts.append({"tip": tip, "base": base, "t": _clock})


## 3D 세계 → 3D 화면 픽셀 → 몸 그림 안 자리 → 2D 세계.
func _to_world(p: Vector3) -> Vector2:
	var px: Vector2 = rig.call("screen_px", p)
	var vp := MetaRef.valid(rig.get("viewport")) as SubViewport
	var vs := Vector2(vp.size) if vp else Vector2.ZERO
	var local := px - vs * 0.5 + sprite.offset
	if sprite.flip_h:
		local.x = -local.x
	return sprite.global_transform * local


func _draw() -> void:
	var n := _pts.size()
	if n < 2 or data.tex == null:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var two := fresh_on()  # 새 판: 칼끝(바깥) 옅은 남색, 손 쪽(안) 진한 남색 — 파도 단면, 꺾임은 둥글게
	var src := BladeCrestFx.smooth(_pts) if two else _pts
	n = src.size()
	for i in n:
		var p: Dictionary = src[n - 1 - i]  # 0 = 새것 (칼끝, 굵은 털 쪽)
		var age := clampf((_clock - float(p["t"])) / maxf(life, 0.001), 0.0, 1.0)
		var tip: Vector2 = p["tip"]
		var base: Vector2 = p["base"]
		var w := 1.0 - age  # 끝으로 갈수록 칼끝 쪽으로 좁아진다
		if two and overshoot > 0.0:  # 새로 나온 몫은 넘쳤다가 돌아온다
			w *= 1.0 + overshoot * sin(clampf(age / 0.3, 0.0, 1.0) * PI)
		pts.append(to_local(tip))
		pts.append(to_local(tip.lerp(base, w)))
		var u := float(i) / float(n - 1)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 1.0))
		var fade := 1.0 - age * age
		var c := Color(color, color.a * fade)
		cols.append(Color(outer, outer.a * fade) if two else c)
		cols.append(Color(inner, inner.a * fade) if two else c)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), data.tex.get_rid())


## 시험용: 지금 띠 점 수.
func point_count() -> int:
	return _pts.size()
